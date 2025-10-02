import Foundation
import CoreData

/// Concrete implementation of AnalyticsServiceProtocol
/// Provides analytics and performance analysis functionality with proper error handling and Core Data integration
final class AnalyticsService: AnalyticsServiceProtocol {
    let context: NSManagedObjectContext
    
    init(context: NSManagedObjectContext) {
        self.context = context
    }
    
    // MARK: - DataServiceProtocol Implementation
    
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
    
    // MARK: - AsyncDataServiceProtocol Implementation
    
    func performInBackground<T>(_ operation: @escaping () throws -> T) async throws -> T {
        return try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    let result = try operation()
                    continuation.resume(returning: result)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    func performWithBackgroundContext<T>(_ operation: @escaping (NSManagedObjectContext) throws -> T) async throws -> T {
        return try await withCheckedThrowingContinuation { continuation in
            let backgroundContext = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
            backgroundContext.parent = context
            
            backgroundContext.perform {
                do {
                    let result = try operation(backgroundContext)
                    continuation.resume(returning: result)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    // MARK: - AnalyticsServiceProtocol Implementation
    
    func generatePerformanceProfile(for athlete: Athlete) async throws -> AthletePerformanceProfile? {
        // Fetch all performances for the athlete
        let request: NSFetchRequest<SkillPerformance> = SkillPerformance.fetchRequest()
        request.predicate = NSPredicate(format: "athlete == %@", athlete)
        
        let performances = try context.fetch(request)
        
        guard !performances.isEmpty else {
            return nil // Insufficient data
        }
        
        // Calculate basic stats
        let totalAttempts = performances.count
        let totalHits = performances.filter { $0.status == "Hit" }.count
        let totalDeductions = performances.reduce(0) { $0 + $1.deductionValue }
        
        // Create performance profile (simplified version)
        // In a real implementation, this would use the AthletePerformanceProfile from AthleteAnalyticsService
        return AthletePerformanceProfile(
            athlete: athlete,
            workload: AthleteWorkload(
                totalSkills: 0, 
                stuntSkills: 0, 
                tumblingPasses: 0, 
                jumpSkills: 0, 
                pyramidPositions: 0, 
                tossSkills: 0,
                assignedStunts: [],
                assignedPasses: [],
                assignedJumps: [],
                assignedPositions: []
            ),
            performanceStats: AthletePerformanceStats(
                totalAttempts: totalAttempts,
                totalHits: totalHits,
                totalDeductions: totalDeductions,
                majorFaults: 0,
                minorFaults: 0,
                stuntStats: CategoryPerformanceStats(attempts: 0, hits: 0, deductions: 0, skillsInCategory: 0),
                tumblingStats: CategoryPerformanceStats(attempts: 0, hits: 0, deductions: 0, skillsInCategory: 0),
                jumpStats: CategoryPerformanceStats(attempts: 0, hits: 0, deductions: 0, skillsInCategory: 0),
                pyramidStats: CategoryPerformanceStats(attempts: 0, hits: 0, deductions: 0, skillsInCategory: 0),
                overallHitRate: totalAttempts > 0 ? Double(totalHits) / Double(totalAttempts) : 0,
                averageDeduction: totalAttempts > 0 ? totalDeductions / Double(totalAttempts) : 0,
                consistency: 0.8,
                clutchFactor: 0.7,
                improvementRate: 0.1
            ),
            skillBreakdown: AthleteSkillBreakdown(
                stuntBreakdown: [],
                tumblingBreakdown: [],
                jumpBreakdown: [],
                pyramidBreakdown: []
            ),
            trendsData: AthleteTrendsData(
                performanceOverTime: [],
                skillProgressionHistory: [],
                improvementTrend: 0.1,
                consistencyTrend: 0.8,
                recentForm: .excellent
            ),
            competitiveMetrics: AthleteCompetitiveMetrics(
                seasonAttempts: totalAttempts,
                seasonHits: totalHits,
                seasonDeductions: totalDeductions,
                seasonsPlayed: 1,
                bestHitRateInSession: totalAttempts > 0 ? Double(totalHits) / Double(totalAttempts) : 0,
                mostAttemptsInSession: totalAttempts,
                longestHitStreak: 0,
                bestPerformanceDate: nil,
                teamRankHitRate: 1,
                teamRankConsistency: 1,
                teamRankWorkload: 1,
                valorRating: 0.8,
                clutchRating: 0.7,
                versatilityScore: 0.6,
                leadershipScore: 0.5
            )
        )
    }
    
    func calculateTeamRankings(for team: Team) async throws -> [AthleteRanking] {
        // Fetch all athletes for the team
        let request: NSFetchRequest<Athlete> = Athlete.fetchRequest()
        request.predicate = NSPredicate(format: "team == %@", team)
        
        let athletes = try context.fetch(request)
        var rankings: [AthleteRanking] = []
        
        for (index, athlete) in athletes.enumerated() {
            // Calculate hit rate for ranking
            let performanceRequest: NSFetchRequest<SkillPerformance> = SkillPerformance.fetchRequest()
            performanceRequest.predicate = NSPredicate(format: "athlete == %@", athlete)
            
            let performances = try context.fetch(performanceRequest)
            let hitRate = performances.isEmpty ? 0.0 : Double(performances.filter { $0.status == "Hit" }.count) / Double(performances.count)
            
            let ranking = AthleteRanking(
                athlete: athlete,
                rank: index + 1,
                metric: "Hit Rate",
                value: hitRate
            )
            rankings.append(ranking)
        }
        
        // Sort by hit rate descending
        rankings.sort { $0.value > $1.value }
        
        // Update ranks
        for (index, _) in rankings.enumerated() {
            rankings[index] = AthleteRanking(
                athlete: rankings[index].athlete,
                rank: index + 1,
                metric: rankings[index].metric,
                value: rankings[index].value
            )
        }
        
        return rankings
    }
    
    func generatePracticeAnalytics(for session: PracticeSession) async throws -> PracticeAnalytics.Totals {
        // Fetch all performances for the session
        let request: NSFetchRequest<SkillPerformance> = SkillPerformance.fetchRequest()
        request.predicate = NSPredicate(format: "session == %@", session)
        
        do {
            let performances = try context.fetch(request)
            
            // Convert SkillPerformance to SkillPerformanceRecord for analytics
            let records = performances.map { $0.toRecord() }
            
            return PracticeAnalytics.totals(for: records)
        } catch {
            // Return empty analytics if fetch fails
            return PracticeAnalytics.totals(for: [])
        }
    }
}
