//
//  AnalyticsService.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData

/// Concrete implementation of AnalyticsServiceProtocol
/// Provides analytics and performance analysis functionality by delegating to AthleteAnalyticsService
final class AnalyticsService: AnalyticsServiceProtocol {
    // MARK: - Constants

    private enum Constants {
        static let errorDomain = "AnalyticsService"
    }

    // MARK: - Properties

    let context: NSManagedObjectContext

    // MARK: - Initialization

    init(context: NSManagedObjectContext) {
        self.context = context
    }

    // Convenience initializer for production use
    convenience init() {
        // Only access PersistenceController.shared when not in test mode
        if TestConfig.kIsRunningTests {
            AppLogger.coreData(
                "AnalyticsService convenience init used during tests.", level: .warning)
        }
        self.init(context: PersistenceController.shared.container.viewContext)
    }

    // MARK: - Protocol Implementations

    func save() throws {
        guard context.hasChanges else { return }
        try context.save()
    }

    func rollback() {
        context.rollback()
    }

    func refresh<T: NSManagedObject>(_ object: T) {
        context.refresh(object, mergeChanges: false)
    }

    func performInBackground<T>(_ operation: @escaping () throws -> T) async throws -> T {
        try await performWithBackgroundContext { _ in try operation() }
    }

    func performWithBackgroundContext<T>(
        _ operation: @escaping (NSManagedObjectContext) throws -> T
    ) async throws -> T {
        let context = self.context
        return try await context.perform {
            try operation(context)
        }
    }

    // MARK: - AnalyticsServiceProtocol Implementation

    func generatePerformanceProfile(for athlete: Athlete) async throws -> AthletePerformanceProfile?
    {
        // AthleteAnalyticsService is @MainActor, so we need to call it on the main actor
        // Capture the athlete's objectID to avoid Sendable issues
        let athleteID = athlete.objectID

        // Create the service on the main actor
        let athleteAnalyticsService = await MainActor.run {
            AthleteAnalyticsService(context: context)
        }

        // Get the athlete from the context and call the async method
        guard let athleteInContext = context.object(with: athleteID) as? Athlete else {
            return nil
        }

        return await athleteAnalyticsService.generatePerformanceProfile(for: athleteInContext)
    }

    func calculateTeamRankings(for team: Team) async throws -> [AthleteRanking] {
        try await performWithBackgroundContext { [self] backgroundContext in
            try self.calculateAthleteRankings(for: team, in: backgroundContext)
        }
    }

    func generatePracticeAnalytics(for session: PracticeSession) async throws
        -> PracticeAnalytics.Totals
    {
        try await performWithBackgroundContext { backgroundContext in
            guard
                let sessionInContext = backgroundContext.object(with: session.objectID)
                    as? PracticeSession
            else {
                throw DataServiceError.fetchFailed(
                    NSError(
                        domain: Constants.errorDomain, code: 1_003,
                        userInfo: [
                            NSLocalizedDescriptionKey: "Practice session not found in context"
                        ]))
            }

            // Fetch all performances for the session synchronously
            let request: NSFetchRequest<SkillPerformance> = SkillPerformance.fetchRequest()
            request.predicate = NSPredicate(format: "session == %@", sessionInContext)

            let performances = try backgroundContext.fetch(request)

            // Convert SkillPerformance to SkillPerformanceRecord for analytics
            let records = performances.map { $0.toRecord() }

            return PracticeAnalytics.totals(for: records)
        }
    }

    // MARK: - Private Helper Methods

    internal func calculateHitRate(from performances: [SkillPerformance]) -> Double {
        guard !performances.isEmpty else { return 0.0 }
        var hits = 0
        for performance in performances where performance.status == "Hit" {
            hits += 1
        }
        return Double(hits) / Double(performances.count)
    }
}
