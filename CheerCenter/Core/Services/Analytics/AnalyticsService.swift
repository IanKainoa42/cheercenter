//
//  AnalyticsService.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation

/// Concrete implementation of AnalyticsServiceProtocol
/// Provides analytics and performance analysis functionality by delegating to AthleteAnalyticsService
final class AnalyticsService: BaseCoreDataService, AnalyticsServiceProtocol {
    // MARK: - Constants
    
    private enum Constants {
        static let errorDomain = "AnalyticsService"
    }
    
    // MARK: - Initialization
    
    init(context: NSManagedObjectContext = PersistenceController.shared.container.viewContext) {
        super.init(context: context)
    }
    
    // MARK: - Protocol Implementations
    
    func save() throws {
        try saveContext()
    }
    
    func rollback() {
        context.rollback()
    }
    
    func refresh<T: NSManagedObject>(_ object: T) {
        context.refresh(object, mergeChanges: false)
    }
    
    func performInBackground<T>(_ operation: @escaping () throws -> T) async throws -> T {
        try await performInBackground(operation: { _ in try operation() })
    }
    
    func performWithBackgroundContext<T>(_ operation: @escaping (NSManagedObjectContext) throws -> T) async throws -> T {
        try await performInBackground(operation: operation)
    }
    
    // MARK: - AnalyticsServiceProtocol Implementation
    
    func generatePerformanceProfile(for athlete: Athlete) async throws -> AthletePerformanceProfile? {
        // AthleteAnalyticsService is @MainActor, so we delegate directly on main actor
        let athleteAnalyticsService = AthleteAnalyticsService(context: context)
        return await athleteAnalyticsService.generatePerformanceProfile(for: athlete)
    }
    
    func calculateTeamRankings(for team: Team) async throws -> [AthleteRanking] {
        try await performWithBackgroundContext { backgroundContext in
            // Resolve team in background context
        guard let teamInContext = backgroundContext.object(with: team.objectID) as? Team else {
            throw DataServiceError.fetchFailed(NSError(domain: Constants.errorDomain, code: 1_002, userInfo: [NSLocalizedDescriptionKey: "Team not found in context"]))
        }
        
        // Fetch athletes for the team synchronously
        let request: NSFetchRequest<Athlete> = Athlete.fetchRequest()
        request.predicate = NSPredicate(format: "team == %@", teamInContext)
        request.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
        // Remove relationship prefetching to avoid Core Data threading issues
        // We'll fetch performances separately in a safer way
        
        let athletes = try backgroundContext.fetch(request)
        
        // Fetch all performances for athletes in background context safely
        let athleteObjectIDs = athletes.map { $0.objectID }
        let performancesRequest: NSFetchRequest<SkillPerformance> = SkillPerformance.fetchRequest()
        performancesRequest.predicate = NSPredicate(format: "athlete IN %@", athleteObjectIDs)
        let allPerformances = try backgroundContext.fetch(performancesRequest)
        
        // Group performances by athlete object ID
        let performancesByAthlete = Dictionary(grouping: allPerformances) { $0.athlete?.objectID }
        
        // Calculate rankings
        let rankings = athletes.compactMap { athlete -> AthleteRanking? in
            guard let athletePerformances = performancesByAthlete[athlete.objectID],
                  !athletePerformances.isEmpty else {
                return nil
            }
            
            let hitRate = self.calculateHitRate(from: athletePerformances)
            return AthleteRanking(
                athlete: athlete,
                rank: 0, // Will be set after sorting
                metric: "Hit Rate",
                value: hitRate
            )
        }
        
        // Sort by hit rate descending and assign ranks
        let sortedRankings = rankings.sorted { $0.value > $1.value }
        return sortedRankings.enumerated().map { index, ranking in
            AthleteRanking(
                athlete: ranking.athlete,
                rank: index + 1,
                metric: ranking.metric,
                value: ranking.value
            )
        }
        }
    }
    
    func generatePracticeAnalytics(for session: PracticeSession) async throws -> PracticeAnalytics.Totals {
        try await performWithBackgroundContext { backgroundContext in
            guard let sessionInContext = backgroundContext.object(with: session.objectID) as? PracticeSession else {
                throw DataServiceError.fetchFailed(NSError(domain: Constants.errorDomain, code: 1_003, userInfo: [NSLocalizedDescriptionKey: "Practice session not found in context"]))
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
    
    private func calculateHitRate(from performances: [SkillPerformance]) -> Double {
        guard !performances.isEmpty else { return 0.0 }
        let hits = performances.filter { $0.status == "Hit" }.count
        return Double(hits) / Double(performances.count)
    }
}
