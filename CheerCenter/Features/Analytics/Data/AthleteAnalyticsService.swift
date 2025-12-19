//
//  AthleteAnalyticsService.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/5/25.
//
// swiftlint:disable file_length

import CoreData
import Foundation

// swiftlint:disable type_body_length

// MARK: - Analytics Service

/// Comprehensive analytics service for athlete performance tracking and analysis.
/// Provides detailed performance profiles, workload analysis, skill breakdowns,
/// trend analysis, and competitive metrics for individual athletes.
@MainActor
class AthleteAnalyticsService: ObservableObject {
    @Published var isCalculating = false
    @Published var lastCalculated: Date?

    private let context: NSManagedObjectContext

    init(context: NSManagedObjectContext) {
        self.context = context
    }

    // Convenience initializer for production use (avoids triggering PersistenceController during tests)
    convenience init() {
        // Only access PersistenceController.shared when not in test mode
        guard !TestConfig.kIsRunningTests else {
            fatalError(
                "AthleteAnalyticsService convenience initializer should not be used during tests. Use init(context:) instead."
            )
        }
        self.init(context: PersistenceController.shared.container.viewContext)
    }

    // MARK: - Component Calculators
    // These calculators are now in separate files for better organization and maintainability

    /// Generate comprehensive performance profile for an athlete
    func generatePerformanceProfile(for athlete: Athlete) async -> AthletePerformanceProfile? {
        guard let team = athlete.team else { return nil }

        isCalculating = true
        defer { isCalculating = false }

        return await withCheckedContinuation { continuation in
            Task.detached { [weak self] in
                guard let self = self else {
                    continuation.resume(returning: nil)
                    return
                }
                do {
                    let profile = try await self.buildProfileOnBackground(
                        athleteID: athlete.objectID,
                        teamID: team.objectID
                    )
                    await MainActor.run {
                        self.lastCalculated = Date()
                        continuation.resume(returning: profile)
                    }
                } catch {
                    await MainActor.run { continuation.resume(returning: nil) }
                }
            }
        }
    }

    // MARK: - Background Build Helpers

    /// Safely retrieves the persistent store coordinator from the main actor context
    nonisolated private func getCoordinator() async -> NSPersistentStoreCoordinator? {
        await MainActor.run { context.persistentStoreCoordinator }
    }

    nonisolated private func buildProfileOnBackground(
        // swiftlint:disable:next nsmanagedobjectid
        athleteID: NSManagedObjectID, teamID: NSManagedObjectID
    ) async throws -> AthletePerformanceProfile {
        // Create background context from same coordinator as service's context for test isolation
        guard let coordinator = await getCoordinator() else {
            throw NSError(
                domain: "Analytics", code: 2,
                userInfo: [NSLocalizedDescriptionKey: "No persistent store coordinator"])
        }

        let backgroundContext = NSManagedObjectContext(
            concurrencyType: .privateQueueConcurrencyType)
        backgroundContext.persistentStoreCoordinator = coordinator
        backgroundContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy

        return try await withCheckedThrowingContinuation { continuation in
            backgroundContext.perform {
                do {
                    let profile = try self.buildProfile(
                        in: backgroundContext, athleteID: athleteID, teamID: teamID)
                    continuation.resume(returning: profile)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    nonisolated private func buildProfile(
        in context: NSManagedObjectContext,
        // swiftlint:disable:next nsmanagedobjectid
        athleteID: NSManagedObjectID,
        // swiftlint:disable:next nsmanagedobjectid
        teamID: NSManagedObjectID
    ) throws -> AthletePerformanceProfile {
        // Fetch athlete and team from background context
        guard let athlete = try? context.existingObject(with: athleteID) as? Athlete else {
            throw NSError(
                domain: "Analytics", code: 1,
                userInfo: [NSLocalizedDescriptionKey: "Athlete not found"])
        }

        guard let team = try? context.existingObject(with: teamID) as? Team else {
            throw NSError(
                domain: "Analytics", code: 2,
                userInfo: [NSLocalizedDescriptionKey: "Team not found"])
        }

        // Get athlete name safely
        let athleteName = athlete.name ?? "Unknown Athlete"

        // Calculate all profile components using the existing calculator methods
        let workload = calculateWorkload(for: athlete)
        let performanceStats = calculatePerformanceStats(for: athlete)
        let skillBreakdown = calculateSkillBreakdown(for: athlete)
        let trendsData = calculateTrendsData(for: athlete)
        let competitiveMetrics = calculateCompetitiveMetrics(for: athlete, team: team)

        // Build and return the performance profile
        return AthletePerformanceProfile(
            athleteID: athleteID,
            athleteName: athleteName,
            workload: workload,
            performanceStats: performanceStats,
            skillBreakdown: skillBreakdown,
            trendsData: trendsData,
            competitiveMetrics: competitiveMetrics
        )
    }

    // MARK: - Private Calculation Methods

    nonisolated private func calculateWorkload(for athlete: Athlete) -> AthleteWorkload {
        WorkloadCalculator.calculate(for: athlete)
    }

    nonisolated private func calculatePerformanceStats(for athlete: Athlete)
        -> AthletePerformanceStats
    {
        PerformanceCalculator.calculate(for: athlete)
    }

    nonisolated private func calculateSkillBreakdown(for athlete: Athlete) -> AthleteSkillBreakdown
    {
        SkillBreakdownCalculator.calculate(for: athlete)
    }

    nonisolated private func calculateTrendsData(for athlete: Athlete) -> AthleteTrendsData {
        TrendsCalculator.calculate(for: athlete)
    }

    nonisolated private func calculateCompetitiveMetrics(for athlete: Athlete, team: Team)
        -> AthleteCompetitiveMetrics
    {
        CompetitiveCalculator.calculate(for: athlete, team: team)
    }

    // MARK: - Helper Methods

    // MARK: - Static Utility Methods

    nonisolated static func calculateOverallRating(
        hitRate: Double, consistency: Double, totalSkills: Int, improvementTrend: Double
    ) -> Double {
        let hitRateScore = hitRate * 30
        let consistencyScore = consistency * 25
        let workloadScore = min(Double(totalSkills) / 10.0, 1.0) * 20
        let improvementScore = improvementTrend * 25
        return hitRateScore + consistencyScore + workloadScore + improvementScore
    }

    nonisolated static func calculateMVPProbability(
        bestHitRate: Double, teamRankConsistency: Int, seasonAttempts: Int, leadershipScore: Double
    ) -> Double {
        let performanceWeight = 0.4
        let consistencyWeight = 0.3
        let workloadWeight = 0.2
        let leadershipWeight = 0.1

        let performanceScore = min(bestHitRate * 100, 100) / 100
        let consistencyScore = min(100 - Double(teamRankConsistency * 10), 100) / 100
        let workloadScore = min(Double(seasonAttempts) / 500, 1.0)
        let leadershipNorm = leadershipScore / 100

        return (performanceScore * performanceWeight) + (consistencyScore * consistencyWeight)
            + (workloadScore * workloadWeight) + (leadershipNorm * leadershipWeight)
    }

    nonisolated static func isStuntSkill(_ skillName: String) -> Bool {
        OfficialSkillsData.shared.isStuntSkillName(skillName)
    }

    nonisolated static func isTumblingSkill(_ skillName: String) -> Bool {
        OfficialSkillsData.shared.isTumblingSkillName(skillName)
    }

    nonisolated static func isRunningTumbling(_ skillName: String) -> Bool {
        OfficialSkillsData.shared.isRunningTumblingSkillName(skillName)
    }

    nonisolated static func isJumpSkill(_ skillName: String) -> Bool {
        OfficialSkillsData.shared.isJumpSkillName(skillName)
    }

    nonisolated static func isTossSkill(_ skillName: String) -> Bool {
        OfficialSkillsData.shared.isTossSkillName(skillName)
    }

    nonisolated static func isPyramidSkill(_ sectionName: String) -> Bool {
        sectionName.lowercased().contains("pyramid")
    }
}
// swiftlint:enable file_length
// swiftlint:enable type_body_length
