import CoreData
import Foundation
import SwiftUI

// MARK: - Athlete Performance Profile

/// Comprehensive performance analytics for an individual athlete
struct AthletePerformanceProfile: Identifiable {
    let id = UUID()
    let athlete: Athlete
    let workload: AthleteWorkload
    let performanceStats: AthletePerformanceStats
    let skillBreakdown: AthleteSkillBreakdown
    let trendsData: AthleteTrendsData
    let competitiveMetrics: AthleteCompetitiveMetrics
    
    /// Overall athlete rating (0-100)
    var overallRating: Double {
        return AthleteAnalyticsService.calculateOverallRating(
            hitRate: performanceStats.overallHitRate,
            consistency: performanceStats.consistency,
            totalSkills: workload.totalSkills,
            improvementTrend: trendsData.improvementTrend
        )
    }
}

// MARK: - Athlete Workload

/// Tracks athlete's skill assignments and workload distribution
struct AthleteWorkload {
    let totalSkills: Int
    let stuntSkills: Int
    let tumblingPasses: Int
    let jumpSkills: Int
    let pyramidPositions: Int
    let tossSkills: Int
    
    // Detailed skill breakdowns
    let assignedStunts: [StuntAssignment]
    let assignedPasses: [PassAssignment]
    let assignedJumps: [JumpAssignment]
    let assignedPositions: [PositionAssignment]
    
    /// Workload intensity (0-1 scale)
    var intensity: Double {
        let maxReasonableSkills = 15.0
        return min(Double(totalSkills) / maxReasonableSkills, 1.0)
    }
    
    /// Primary role based on skill distribution
    var primaryRole: AthleteRole {
        return AthleteRole.determinePrimaryRole(
            stuntSkills: stuntSkills,
            tumblingPasses: tumblingPasses,
            jumpSkills: jumpSkills
        )
    }
}

enum AthleteRole: String, CaseIterable {
    case stuntSpecialist = "Stunt Specialist"
    case tumblingSpecialist = "Tumbling Specialist"
    case jumpSpecialist = "Jump Specialist"
    case allAround = "All-Around"
    case pyramidSpecialist = "Pyramid Specialist"
    
    /// Determine primary role based on skill distribution
    static func determinePrimaryRole(stuntSkills: Int, tumblingPasses: Int, jumpSkills: Int) -> AthleteRole {
        if stuntSkills > max(tumblingPasses, jumpSkills) && stuntSkills > 0 {
            return .stuntSpecialist
        } else if tumblingPasses > max(stuntSkills, jumpSkills) && tumblingPasses > 0 {
            return .tumblingSpecialist
        } else if jumpSkills > max(stuntSkills, tumblingPasses) && jumpSkills > 0 {
            return .jumpSpecialist
        } else {
            return .allAround
        }
    }
}

// MARK: - Performance Statistics

/// Detailed performance statistics for an athlete
struct AthletePerformanceStats {
    let totalAttempts: Int
    let totalHits: Int
    let totalDeductions: Double
    let majorFaults: Int
    let minorFaults: Int
    
    // Category-specific stats
    let stuntStats: CategoryPerformanceStats
    let tumblingStats: CategoryPerformanceStats
    let jumpStats: CategoryPerformanceStats
    let pyramidStats: CategoryPerformanceStats
    
    // Advanced metrics
    let overallHitRate: Double
    let averageDeduction: Double
    let consistency: Double // Based on variance in performance
    let clutchFactor: Double // Performance under pressure (later practices)
    let improvementRate: Double // Rate of improvement over time
    
    /// Points contributed to team scoring
    var pointsContributed: Double {
        // Calculate based on successful skill executions and scoring value
        return Double(totalHits) * 0.1 - totalDeductions
    }
    
    /// Performance grade (A+ to F)
    var performanceGrade: String {
        let percentage = overallHitRate * 100
        switch percentage {
        case 95...: return "A+"
        case 90..<95: return "A"
        case 85..<90: return "A-"
        case 80..<85: return "B+"
        case 75..<80: return "B"
        case 70..<75: return "B-"
        case 65..<70: return "C+"
        case 60..<65: return "C"
        case 55..<60: return "C-"
        case 50..<55: return "D"
        default: return "F"
        }
    }
}

/// Performance statistics for a specific skill category
struct CategoryPerformanceStats {
    let attempts: Int
    let hits: Int
    let deductions: Double
    let hitRate: Double
    let averageDeduction: Double
    let skillsInCategory: Int
    
    init(attempts: Int, hits: Int, deductions: Double, skillsInCategory: Int) {
        self.attempts = attempts
        self.hits = hits
        self.deductions = deductions
        self.hitRate = attempts > 0 ? Double(hits) / Double(attempts) : 0
        self.averageDeduction = attempts > 0 ? deductions / Double(attempts) : 0
        self.skillsInCategory = skillsInCategory
    }
}

// MARK: - Skill Breakdown

/// Detailed breakdown of specific skills and assignments
struct AthleteSkillBreakdown {
    let stuntBreakdown: [SkillPerformanceDetail]
    let tumblingBreakdown: [SkillPerformanceDetail]
    let jumpBreakdown: [SkillPerformanceDetail]
    let pyramidBreakdown: [SkillPerformanceDetail]
}

struct SkillPerformanceDetail: Identifiable {
    let id = UUID()
    let skillName: String
    let skillType: String
    let difficulty: String
    let attempts: Int
    let hits: Int
    let deductions: Double
    let hitRate: Double
    let lastPerformed: Date?
    let improvementTrend: Double // -1 to 1, negative is declining
    
    var status: SkillStatus {
        if hitRate >= 0.9 { return .mastered }
        if hitRate >= 0.7 { return .proficient }
        if hitRate >= 0.5 { return .developing }
        return .struggling
    }
}

enum SkillStatus: String, CaseIterable {
    case mastered = "Mastered"
    case proficient = "Proficient"
    case developing = "Developing"
    case struggling = "Struggling"
    
    var colorName: String {
        switch self {
        case .mastered: return "green"
        case .proficient: return "blue"
        case .developing: return "orange"
        case .struggling: return "red"
        }
    }
    
    /// Provides color mappings for skill status levels using the app's semantic color system.
    /// Colors are mapped to convey performance levels: success (green) for mastered skills,
    /// info (blue) for proficient skills, warning (orange) for developing skills, and error (red) for struggling skills.
    var color: Color {
        switch self {
        case .mastered: return AppColors.success
        case .proficient: return AppColors.info
        case .developing: return AppColors.warning
        case .struggling: return AppColors.error
        }
    }
}

// MARK: - Assignment Details

struct StuntAssignment {
    let stuntName: String
    let role: StuntRole
    let difficulty: String
    let section: String
}

struct PassAssignment {
    let passName: String
    let passType: PassType
    let difficulty: String
    let section: String
}

struct JumpAssignment {
    let jumpName: String
    let jumpType: JumpType
    let difficulty: String
    let section: String
}

struct PositionAssignment {
    let positionName: String
    let section: String
    let importance: PositionImportance
}

enum StuntRole: String, CaseIterable {
    case flyer = "Flyer"
    case mainBase = "Main Base"
    case sideBase = "Side Base"
    case frontSpot = "Front Spot"
    case spotter = "Spotter"
}

enum PassType: String, CaseIterable {
    case standingTumbling = "Standing Tumbling"
    case runningTumbling = "Running Tumbling"
}

enum JumpType: String, CaseIterable {
    case individual = "Individual"
    case connected = "Connected Sequence"
    case formation = "Formation"
    
    /// Determine jump type based on skill name analysis
    static func determineJumpType(from skillName: String) -> JumpType {
        let lowercased = skillName.lowercased()
        if lowercased.contains("sequence") || lowercased.contains("connected") {
            return .connected
        } else if lowercased.contains("formation") {
            return .formation
        } else {
            return .individual
        }
    }
}

enum PositionImportance: String, CaseIterable {
    case critical = "Critical"
    case important = "Important"
    case supporting = "Supporting"
    
    /// Determine position importance based on role and section
    static func determineImportance(for role: StuntRole, in section: String) -> PositionImportance {
        switch role {
        case .flyer:
            return .critical
        case .mainBase:
            return .important
        case .sideBase, .frontSpot:
            return .important
        case .spotter:
            return .supporting
        }
    }
}

// MARK: - Trends and Analytics

/// Historical performance trends for an athlete
struct AthleteTrendsData {
    let performanceOverTime: [PerformanceDataPoint]
    let skillProgressionHistory: [SkillProgressionPoint]
    let improvementTrend: Double // -1 to 1, positive is improving
    let consistencyTrend: Double // 0 to 1, higher is more consistent
    let recentForm: RecentFormStatus
}

struct PerformanceDataPoint {
    let date: Date
    let hitRate: Double
    let deductions: Double
    let attempts: Int
}

struct SkillProgressionPoint {
    let date: Date
    let skillName: String
    let hitRate: Double
    let difficulty: String
}

enum RecentFormStatus: String, CaseIterable {
    case excellent = "Excellent"
    case good = "Good"
    case average = "Average"
    case concerningDecline = "Concerning Decline"
    case needsImprovement = "Needs Improvement"
    
    var colorName: String {
        switch self {
        case .excellent: return "green"
        case .good: return "blue"
        case .average: return "orange"
        case .concerningDecline: return "red"
        case .needsImprovement: return "purple"
        }
    }
    
    /// Provides color mappings for recent form status using the app's semantic color system.
    /// Colors follow the same semantic pattern: success (green) for excellent performance,
    /// info (blue) for good performance, warning (orange) for average/needs improvement,
    /// and error (red) for concerning decline.
    var color: Color {
        switch self {
        case .excellent: return AppColors.success
        case .good: return AppColors.info
        case .average: return AppColors.warning
        case .concerningDecline: return AppColors.error
        case .needsImprovement: return AppColors.warning
        }
    }
}

// MARK: - Competitive Metrics

/// ESPN/Trading card style competitive metrics
struct AthleteCompetitiveMetrics {
    // Season totals
    let seasonAttempts: Int
    let seasonHits: Int
    let seasonDeductions: Double
    let seasonsPlayed: Int
    
    // Career highs
    let bestHitRateInSession: Double
    let mostAttemptsInSession: Int
    let longestHitStreak: Int
    let bestPerformanceDate: Date?
    
    // Comparative rankings
    let teamRankHitRate: Int // Rank among team members
    let teamRankConsistency: Int
    let teamRankWorkload: Int
    
    // Advanced metrics
    let valorRating: Double // Overall performance rating
    let clutchRating: Double // Performance in high-pressure situations
    let versatilityScore: Double // Based on number of different skills
    let leadershipScore: Double // Based on tenure and performance
    
    /// MVP probability based on comprehensive metrics
    var mvpProbability: Double {
        return AthleteAnalyticsService.calculateMVPProbability(
            bestHitRate: bestHitRateInSession,
            teamRankConsistency: teamRankConsistency,
            seasonAttempts: seasonAttempts,
            leadershipScore: leadershipScore
        )
    }
}

// MARK: - Analytics Service

/// Comprehensive analytics service for athlete performance tracking and analysis.
/// Provides detailed performance profiles, workload analysis, skill breakdowns,
/// trend analysis, and competitive metrics for individual athletes.
@MainActor
class AthleteAnalyticsService: ObservableObject {
    @Published var isCalculating = false
    @Published var lastCalculated: Date?
    
    private let context: NSManagedObjectContext
    
    nonisolated init(context: NSManagedObjectContext = PersistenceController.shared.container.viewContext) {
        self.context = context
    }
    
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
                    let athleteObjectID = athlete.objectID
                    let teamObjectID = team.objectID
                    
                    let profile = try await BackgroundContextPool.shared.performWithBackgroundContext { backgroundContext in
                        guard let athleteInContext = backgroundContext.object(with: athleteObjectID) as? Athlete,
                              let teamInContext = backgroundContext.object(with: teamObjectID) as? Team else {
                            throw NSError(domain: "Analytics", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to resolve athlete context"])
                        }
                        
                        // Create a local analytics service instance to avoid retain cycles
                        let localService = AthleteAnalyticsService(context: backgroundContext)
                        let workload = localService.calculateWorkload(for: athleteInContext)
                        let performanceStats = localService.calculatePerformanceStats(for: athleteInContext)
                        let skillBreakdown = localService.calculateSkillBreakdown(for: athleteInContext)
                        let trendsData = localService.calculateTrendsData(for: athleteInContext)
                        let competitiveMetrics = localService.calculateCompetitiveMetrics(for: athleteInContext, team: teamInContext)
                        
                        return AthletePerformanceProfile(
                            athlete: athleteInContext,
                            workload: workload,
                            performanceStats: performanceStats,
                            skillBreakdown: skillBreakdown,
                            trendsData: trendsData,
                            competitiveMetrics: competitiveMetrics
                        )
                    }
                    
                    await MainActor.run {
                        self.lastCalculated = Date()
                        continuation.resume(returning: profile)
                    }
                } catch {
                    await MainActor.run {
                        continuation.resume(returning: nil)
                    }
                }
            }
        }
    }
    
    // MARK: - Private Calculation Methods
    
    nonisolated private func calculateWorkload(for athlete: Athlete) -> AthleteWorkload {
        guard let skills = athlete.skills as? Set<Skill> else {
            return AthleteWorkload(
                totalSkills: 0, stuntSkills: 0, tumblingPasses: 0, 
                jumpSkills: 0, pyramidPositions: 0, tossSkills: 0,
                assignedStunts: [], assignedPasses: [], 
                assignedJumps: [], assignedPositions: []
            )
        }
        
        var stuntCount = 0
        var tumblingCount = 0
        var jumpCount = 0
        var pyramidCount = 0
        var tossCount = 0
        
        var stunts: [StuntAssignment] = []
        var passes: [PassAssignment] = []
        var jumps: [JumpAssignment] = []
        var positions: [PositionAssignment] = []
        
        for skill in skills {
            // Validate skill object before accessing its properties
            guard CoreDataSafetyUtils.isValidObject(skill) else { continue }
            
            let skillName = skill.name ?? "Unknown"
            let difficulty = skill.difficulty ?? "Unknown"
            let sectionName = skill.sectionName ?? "Unknown"
            
            // Categorize skills based on type
            if Self.isStuntSkill(skillName) {
                // For stunt skills: count stunt group instances (1 group = 1 skill instance)
                if let stuntGroups = CoreDataSafetyUtils.safeGetObjects(skill.stuntGroups, as: StuntGroup.self) {
                    stuntCount += stuntGroups.count
                    for stuntGroup in stuntGroups {
                        let role = determineStuntRole(for: athlete, in: stuntGroup)
                        stunts.append(StuntAssignment(
                            stuntName: skillName,
                            role: role,
                            difficulty: difficulty,
                            section: sectionName
                        ))
                    }
                }
            } else if Self.isTumblingSkill(skillName) {
                // For individual skills: 1 athlete = 1 skill instance
                tumblingCount += 1
                let passType: PassType = Self.isRunningTumbling(skillName) ? .runningTumbling : .standingTumbling
                passes.append(PassAssignment(
                    passName: skillName,
                    passType: passType,
                    difficulty: difficulty,
                    section: sectionName
                ))
            } else if Self.isJumpSkill(skillName) {
                // For individual skills: 1 athlete = 1 skill instance
                jumpCount += 1
                jumps.append(JumpAssignment(
                    jumpName: skillName,
                    jumpType: JumpType.determineJumpType(from: skillName),
                    difficulty: difficulty,
                    section: sectionName
                ))
            } else if Self.isPyramidSkill(sectionName) {
                // For individual skills: 1 athlete = 1 skill instance
                pyramidCount += 1
                positions.append(PositionAssignment(
                    positionName: skillName,
                    section: sectionName,
                    importance: PositionImportance.determineImportance(for: .spotter, in: sectionName)
                ))
            } else if Self.isTossSkill(skillName) {
                // For toss skills: count stunt group instances (1 group = 1 skill instance)
                if let stuntGroups = CoreDataSafetyUtils.safeGetObjects(skill.stuntGroups, as: StuntGroup.self) {
                    tossCount += stuntGroups.count
                }
            }
        }
        
        // Add stunt group positions even without specific skills
        // Use safe relationship access to prevent Core Data crashes
        if CoreDataSafetyUtils.isValidObject(athlete) {
            if let stuntGroups = CoreDataSafetyUtils.safeGetObjects(athlete.stuntGroupsAsFlyer, as: StuntGroup.self) {
                for group in stuntGroups {
                positions.append(PositionAssignment(
                    positionName: "Flyer - \(group.name ?? "Unknown")",
                    section: "Stunts",
                    importance: PositionImportance.determineImportance(for: .flyer, in: "Stunts")
                ))
                }
            }
        }
        
        return AthleteWorkload(
            totalSkills: skills.count,
            stuntSkills: stuntCount,
            tumblingPasses: tumblingCount,
            jumpSkills: jumpCount,
            pyramidPositions: pyramidCount,
            tossSkills: tossCount,
            assignedStunts: stunts,
            assignedPasses: passes,
            assignedJumps: jumps,
            assignedPositions: positions
        )
    }
    
    nonisolated private func calculatePerformanceStats(for athlete: Athlete) -> AthletePerformanceStats {
        guard let performances = athlete.performances as? Set<SkillPerformance> else {
            return self.createEmptyPerformanceStats()
        }
        
        let totalAttempts = performances.count
        let hits = performances.filter { $0.statusValue.isHit }.count
        let totalDeductions = performances.reduce(0.0) { $0 + max($1.deductionValue, 0) }
        let majorFaults = performances.filter { $0.statusValue.isMajorFault }.count
        let minorFaults = totalAttempts - hits - majorFaults
        
        // Category-specific calculations with optimized skill counting
        let skillCounts = calculateSkillCounts(for: athlete)
        let categorizedPerformances = categorizePerformances(performances)
        
        let stuntStats = calculateCategoryStats(categorizedPerformances.stunt, skillCount: skillCounts.stunt)
        let tumblingStats = calculateCategoryStats(categorizedPerformances.tumbling, skillCount: skillCounts.tumbling)
        let jumpStats = calculateCategoryStats(categorizedPerformances.jump, skillCount: skillCounts.jump)
        let pyramidStats = calculateCategoryStats(categorizedPerformances.pyramid, skillCount: skillCounts.pyramid)
        
        let hitRate = totalAttempts > 0 ? Double(hits) / Double(totalAttempts) : 0
        let avgDeduction = totalAttempts > 0 ? totalDeductions / Double(totalAttempts) : 0
        
        // Calculate consistency (inverse of performance variance)
        let consistency = calculateConsistency(from: performances)
        let clutchFactor = calculateClutchFactor(from: performances)
        let improvementRate = calculateImprovementRate(from: performances)
        
        return AthletePerformanceStats(
            totalAttempts: totalAttempts,
            totalHits: hits,
            totalDeductions: totalDeductions,
            majorFaults: majorFaults,
            minorFaults: minorFaults,
            stuntStats: stuntStats,
            tumblingStats: tumblingStats,
            jumpStats: jumpStats,
            pyramidStats: pyramidStats,
            overallHitRate: hitRate,
            averageDeduction: avgDeduction,
            consistency: consistency,
            clutchFactor: clutchFactor,
            improvementRate: improvementRate
        )
    }
    
    nonisolated private func calculateSkillBreakdown(for athlete: Athlete) -> AthleteSkillBreakdown {
        guard let performances = athlete.performances as? Set<SkillPerformance> else {
            return AthleteSkillBreakdown(
                stuntBreakdown: [],
                tumblingBreakdown: [],
                jumpBreakdown: [],
                pyramidBreakdown: []
            )
        }
        
        // Group performances by skill
        let groupedPerformances = Dictionary(grouping: performances) { $0.displaySkillName }
        
        let stuntBreakdown = createSkillDetails(from: groupedPerformances, filter: { Self.isStuntSkill($0) })
        let tumblingBreakdown = createSkillDetails(from: groupedPerformances, filter: { Self.isTumblingSkill($0) })
        let jumpBreakdown = createSkillDetails(from: groupedPerformances, filter: { Self.isJumpSkill($0) })
        let pyramidBreakdown = createSkillDetails(from: groupedPerformances, filter: { skillName in
            // For pyramid, check if any performance has a pyramid section
            return groupedPerformances[skillName]?.first?.skill?.sectionName?.lowercased().contains("pyramid") ?? false
        })
        
        return AthleteSkillBreakdown(
            stuntBreakdown: stuntBreakdown,
            tumblingBreakdown: tumblingBreakdown,
            jumpBreakdown: jumpBreakdown,
            pyramidBreakdown: pyramidBreakdown
        )
    }
    
    nonisolated private func calculateTrendsData(for athlete: Athlete) -> AthleteTrendsData {
        guard let performances = athlete.performances as? Set<SkillPerformance> else {
            return AthleteTrendsData(
                performanceOverTime: [],
                skillProgressionHistory: [],
                improvementTrend: 0,
                consistencyTrend: 0,
                recentForm: .average
            )
        }
        
        // Group performances by session date
        let groupedBySession = Dictionary(grouping: performances) { $0.session?.date ?? Date.distantPast }
        
        let performanceOverTime: [PerformanceDataPoint] = groupedBySession.compactMap { date, sessionPerformances in
            let hits = sessionPerformances.filter { $0.statusValue.isHit }.count
            let attempts = sessionPerformances.count
            let deductions = sessionPerformances.reduce(0.0) { $0 + max($1.deductionValue, 0) }
            let hitRate = attempts > 0 ? Double(hits) / Double(attempts) : 0
            
            return PerformanceDataPoint(
                date: date,
                hitRate: hitRate,
                deductions: deductions,
                attempts: attempts
            )
        }.sorted { $0.date < $1.date }
        
        let improvementTrend = self.calculateImprovementTrend(from: performanceOverTime)
        let consistencyTrend = self.calculateConsistencyTrend(from: performanceOverTime)
        let recentForm = self.determineRecentForm(from: performanceOverTime)
        
        // Skill progression history
        let skillProgressionHistory = calculateSkillProgression(from: performances)
        
        return AthleteTrendsData(
            performanceOverTime: performanceOverTime,
            skillProgressionHistory: skillProgressionHistory,
            improvementTrend: improvementTrend,
            consistencyTrend: consistencyTrend,
            recentForm: recentForm
        )
    }
    
    nonisolated private func calculateCompetitiveMetrics(for athlete: Athlete, team: Team) -> AthleteCompetitiveMetrics {
        guard let performances = athlete.performances as? Set<SkillPerformance> else {
            return self.createEmptyCompetitiveMetrics()
        }
        
        let seasonAttempts = performances.count
        let seasonHits = performances.filter { $0.statusValue.isHit }.count
        let seasonDeductions = performances.reduce(0.0) { $0 + max($1.deductionValue, 0) }
        
        // Calculate career highs
        let sessionPerformances = Dictionary(grouping: performances) { $0.session?.date ?? Date.distantPast }
        let bestSessionHitRate = sessionPerformances.values.map { sessionPerfs in
            let hits = sessionPerfs.filter { $0.statusValue.isHit }.count
            return sessionPerfs.count > 0 ? Double(hits) / Double(sessionPerfs.count) : 0
        }.max() ?? 0
        
        let mostAttemptsInSession = sessionPerformances.values.map { $0.count }.max() ?? 0
        let longestHitStreak = calculateLongestHitStreak(from: performances)
        
        // Calculate actual team rankings by comparing against other athletes
        let teamRankHitRate = calculateTeamRanking(for: athlete, team: team, metric: .hitRate)
        let teamRankConsistency = calculateTeamRanking(for: athlete, team: team, metric: .consistency)
        let teamRankWorkload = calculateTeamRanking(for: athlete, team: team, metric: .workload)
        
        // Advanced metrics
        let valorRating = calculateValorRating(performances: performances, attempts: seasonAttempts, hits: seasonHits)
        let clutchRating = calculateClutchFactor(from: performances) * 100
        let versatilityScore = calculateVersatilityScore(for: athlete)
        let leadershipScore = calculateLeadershipScore(for: athlete, team: team)
        
        return AthleteCompetitiveMetrics(
            seasonAttempts: seasonAttempts,
            seasonHits: seasonHits,
            seasonDeductions: seasonDeductions,
            seasonsPlayed: calculateSeasonsPlayed(for: athlete),
            bestHitRateInSession: bestSessionHitRate,
            mostAttemptsInSession: mostAttemptsInSession,
            longestHitStreak: longestHitStreak,
            bestPerformanceDate: sessionPerformances.keys.max(),
            teamRankHitRate: teamRankHitRate,
            teamRankConsistency: teamRankConsistency,
            teamRankWorkload: teamRankWorkload,
            valorRating: valorRating,
            clutchRating: clutchRating,
            versatilityScore: versatilityScore,
            leadershipScore: leadershipScore
        )
    }
    
    // MARK: - Helper Methods
    
    // MARK: - Static Utility Methods
    
    nonisolated static func calculateOverallRating(hitRate: Double, consistency: Double, totalSkills: Int, improvementTrend: Double) -> Double {
        let hitRateScore = hitRate * 30
        let consistencyScore = consistency * 25
        let workloadScore = min(Double(totalSkills) / 10.0, 1.0) * 20
        let improvementScore = improvementTrend * 25
        return hitRateScore + consistencyScore + workloadScore + improvementScore
    }
    
    nonisolated static func calculateMVPProbability(bestHitRate: Double, teamRankConsistency: Int, seasonAttempts: Int, leadershipScore: Double) -> Double {
        let performanceWeight = 0.4
        let consistencyWeight = 0.3
        let workloadWeight = 0.2
        let leadershipWeight = 0.1
        
        let performanceScore = min(bestHitRate * 100, 100) / 100
        let consistencyScore = min(100 - Double(teamRankConsistency * 10), 100) / 100
        let workloadScore = min(Double(seasonAttempts) / 500, 1.0)
        let leadershipNorm = leadershipScore / 100
        
        return (performanceScore * performanceWeight) + 
               (consistencyScore * consistencyWeight) + 
               (workloadScore * workloadWeight) + 
               (leadershipNorm * leadershipWeight)
    }
    
    nonisolated static func isStuntSkill(_ skillName: String) -> Bool {
        return OfficialSkillsData.shared.isStuntSkill(skillName)
    }
    
    nonisolated static func isTumblingSkill(_ skillName: String) -> Bool {
        return OfficialSkillsData.shared.isTumblingSkill(skillName)
    }
    
    nonisolated static func isRunningTumbling(_ skillName: String) -> Bool {
        return OfficialSkillsData.shared.isRunningTumblingSkill(skillName)
    }
    
    nonisolated static func isJumpSkill(_ skillName: String) -> Bool {
        return OfficialSkillsData.shared.isJumpSkill(skillName)
    }
    
    nonisolated static func isTossSkill(_ skillName: String) -> Bool {
        return OfficialSkillsData.shared.isTossSkill(skillName)
    }
    
    nonisolated static func isPyramidSkill(_ sectionName: String) -> Bool {
        return sectionName.lowercased().contains("pyramid")
    }
    
    nonisolated private func determineStuntRole(for athlete: Athlete, in stuntGroup: StuntGroup) -> StuntRole {
        // Use safe object comparison to avoid Core Data crashes
        if CoreDataSafetyUtils.safeObjectComparison(stuntGroup.flyer, athlete) { return .flyer }
        if CoreDataSafetyUtils.safeObjectComparison(stuntGroup.mainBase, athlete) { return .mainBase }
        if CoreDataSafetyUtils.safeObjectComparison(stuntGroup.sideBase, athlete) { return .sideBase }
        if CoreDataSafetyUtils.safeObjectComparison(stuntGroup.frontSpot, athlete) { return .frontSpot }
        if CoreDataSafetyUtils.safeObjectComparison(stuntGroup.spotter, athlete) { return .spotter }
        return .spotter // Default
    }
    
    nonisolated private func calculateCategoryStats(_ performances: Set<SkillPerformance>, skillCount: Int) -> CategoryPerformanceStats {
        let attempts = performances.count
        let hits = performances.filter { $0.statusValue.isHit }.count
        let deductions = performances.reduce(0.0) { $0 + max($1.deductionValue, 0) }
        
        return CategoryPerformanceStats(
            attempts: attempts,
            hits: hits,
            deductions: deductions,
            skillsInCategory: skillCount
        )
    }
    
    nonisolated private func calculateConsistency(from performances: Set<SkillPerformance>) -> Double {
        // Calculate consistency based on variance in hit rates across sessions
        let sessionGroups = Dictionary(grouping: performances) { $0.session?.date ?? Date.distantPast }
        
        guard sessionGroups.count > 1 else { return 1.0 }
        
        // Pre-calculate hit rates for all sessions
        let sessionHitRates = sessionGroups.values.compactMap { sessionPerfs -> Double? in
            guard !sessionPerfs.isEmpty else { return nil }
            let hits = sessionPerfs.reduce(0) { count, perf in count + (perf.statusValue.isHit ? 1 : 0) }
            return Double(hits) / Double(sessionPerfs.count)
        }
        
        guard sessionHitRates.count > 1 else { return 1.0 }
        
        // Calculate variance more efficiently
        let mean = sessionHitRates.reduce(0, +) / Double(sessionHitRates.count)
        let variance = sessionHitRates.reduce(0) { $0 + pow($1 - mean, 2) } / Double(sessionHitRates.count)
        let standardDeviation = sqrt(variance)
        
        // Convert to consistency score (lower variance = higher consistency)
        return max(0, 1.0 - standardDeviation)
    }
    
    nonisolated private func calculateClutchFactor(from performances: Set<SkillPerformance>) -> Double {
        // Analyze performance in later sessions (last 25% of sessions) vs earlier sessions
        let sortedPerformances = performances.sorted { 
            ($0.session?.date ?? Date.distantPast) < ($1.session?.date ?? Date.distantPast) 
        }
        
        guard sortedPerformances.count >= 4 else { return 0.5 } // Default for insufficient data
        
        let splitPoint = max(1, sortedPerformances.count / 4)
        let earlyPerformances = Array(sortedPerformances.prefix(splitPoint))
        let latePerformances = Array(sortedPerformances.suffix(splitPoint))
        
        let earlyHitRate = earlyPerformances.isEmpty ? 0 : Double(earlyPerformances.filter { $0.statusValue.isHit }.count) / Double(earlyPerformances.count)
        let lateHitRate = latePerformances.isEmpty ? 0 : Double(latePerformances.filter { $0.statusValue.isHit }.count) / Double(latePerformances.count)
        
        // Clutch factor is improvement in later sessions (0-1 scale)
        return max(0, min(1, lateHitRate - earlyHitRate + 0.5))
    }
    
    nonisolated private func calculateImprovementRate(from performances: Set<SkillPerformance>) -> Double {
        // Analyze trend over time using linear regression
        let sortedPerformances = performances.sorted { 
            ($0.session?.date ?? Date.distantPast) < ($1.session?.date ?? Date.distantPast) 
        }
        
        guard sortedPerformances.count >= 3 else { return 0.0 }
        
        // Group by session and calculate hit rate for each session
        let sessionGroups = Dictionary(grouping: sortedPerformances) { $0.session?.date ?? Date.distantPast }
        let sessionData = sessionGroups.compactMap { date, perfs -> (x: Double, y: Double)? in
            guard !perfs.isEmpty else { return nil }
            let hitRate = Double(perfs.filter { $0.statusValue.isHit }.count) / Double(perfs.count)
            
            // Safely calculate session index with proper error handling
            guard let sessionIndex = sortedPerformances.firstIndex(where: { $0.session?.date == date }) else {
                return nil
            }
            return (x: Double(sessionIndex), y: hitRate)
        }.sorted { $0.x < $1.x }
        
        guard sessionData.count >= 2 else { return 0.0 }
        
        // Simple linear regression to find slope (improvement rate)
        let n = Double(sessionData.count)
        let sumX = sessionData.reduce(0) { $0 + $1.x }
        let sumY = sessionData.reduce(0) { $0 + $1.y }
        let sumXY = sessionData.reduce(0) { $0 + $1.x * $1.y }
        let sumX2 = sessionData.reduce(0) { $0 + $1.x * $1.x }
        
        let slope = (n * sumXY - sumX * sumY) / (n * sumX2 - sumX * sumX)
        
        // Return improvement rate as positive slope (0-1 scale)
        return max(0, min(1, slope + 0.5))
    }
    
    nonisolated private func createEmptyPerformanceStats() -> AthletePerformanceStats {
        let emptyCategory = CategoryPerformanceStats(attempts: 0, hits: 0, deductions: 0, skillsInCategory: 0)
        return AthletePerformanceStats(
            totalAttempts: 0,
            totalHits: 0,
            totalDeductions: 0,
            majorFaults: 0,
            minorFaults: 0,
            stuntStats: emptyCategory,
            tumblingStats: emptyCategory,
            jumpStats: emptyCategory,
            pyramidStats: emptyCategory,
            overallHitRate: 0,
            averageDeduction: 0,
            consistency: 0,
            clutchFactor: 0,
            improvementRate: 0
        )
    }
    
    nonisolated private func createSkillDetails(from groupedPerformances: [String: [SkillPerformance]], filter: (String) -> Bool) -> [SkillPerformanceDetail] {
        return groupedPerformances.compactMap { skillName, performances in
            guard filter(skillName) else { return nil }
            
            let attempts = performances.count
            let hits = performances.filter { $0.statusValue.isHit }.count
            let deductions = performances.reduce(0.0) { $0 + max($1.deductionValue, 0) }
            let hitRate = attempts > 0 ? Double(hits) / Double(attempts) : 0
            let lastPerformed = performances.compactMap { $0.session?.date }.max()
            
            return SkillPerformanceDetail(
                skillName: skillName,
                skillType: determineSkillType(skillName),
                difficulty: performances.first?.skill?.difficulty ?? "Unknown",
                attempts: attempts,
                hits: hits,
                deductions: deductions,
                hitRate: hitRate,
                lastPerformed: lastPerformed,
                improvementTrend: calculateSkillImprovementTrend(skillPerformances: performances)
            )
        }.sorted { $0.hitRate > $1.hitRate }
    }
    
    nonisolated private func determineSkillType(_ skillName: String) -> String {
        if Self.isStuntSkill(skillName) { return "Stunt" }
        if Self.isTumblingSkill(skillName) { return "Tumbling" }
        if Self.isJumpSkill(skillName) { return "Jump" }
        if Self.isTossSkill(skillName) { return "Toss" }
        return "Other"
    }
    
    nonisolated private func calculateImprovementTrend(from dataPoints: [PerformanceDataPoint]) -> Double {
        guard dataPoints.count >= 2 else { return 0 }
        
        // Simple linear regression slope
        let n = Double(dataPoints.count)
        let sumX = dataPoints.enumerated().reduce(0.0) { $0 + Double($1.offset) }
        let sumY = dataPoints.reduce(0.0) { $0 + $1.hitRate }
        let sumXY = dataPoints.enumerated().reduce(0.0) { $0 + Double($1.offset) * $1.element.hitRate }
        let sumX2 = dataPoints.enumerated().reduce(0.0) { $0 + Double($1.offset * $1.offset) }
        
        let slope = (n * sumXY - sumX * sumY) / (n * sumX2 - sumX * sumX)
        return min(max(slope, -1.0), 1.0) // Normalize to -1 to 1
    }
    
    nonisolated private func calculateConsistencyTrend(from dataPoints: [PerformanceDataPoint]) -> Double {
        guard dataPoints.count >= 3 else { return 0.5 }
        
        // Calculate variance over time
        let hitRates = dataPoints.map { $0.hitRate }
        let mean = hitRates.reduce(0, +) / Double(hitRates.count)
        let variance = hitRates.reduce(0) { $0 + pow($1 - mean, 2) } / Double(hitRates.count)
        
        return max(0, 1.0 - sqrt(variance))
    }
    
    nonisolated private func determineRecentForm(from dataPoints: [PerformanceDataPoint]) -> RecentFormStatus {
        guard let recentData = dataPoints.suffix(3).last else { return .average }
        
        let recentHitRate = recentData.hitRate
        
        switch recentHitRate {
        case 0.9...: return .excellent
        case 0.75..<0.9: return .good
        case 0.6..<0.75: return .average
        case 0.4..<0.6: return .concerningDecline
        default: return .needsImprovement
        }
    }
    
    nonisolated private func calculateSkillProgression(from performances: Set<SkillPerformance>) -> [SkillProgressionPoint] {
        // Group by skill and calculate progression over time
        let skillGroups = Dictionary(grouping: performances) { $0.displaySkillName }
        
        return skillGroups.flatMap { skillName, skillPerformances in
            let sortedPerformances = skillPerformances.sorted { 
                ($0.session?.date ?? Date.distantPast) < ($1.session?.date ?? Date.distantPast) 
            }
            
            return stride(from: 0, to: sortedPerformances.count, by: max(1, sortedPerformances.count / 5))
                .compactMap { (index: Int) -> SkillProgressionPoint? in
                    guard index < sortedPerformances.count else { return nil }
                    let performance = sortedPerformances[index]
                    
                    // Calculate hit rate for performances up to this point
                    let performancesToDate = Array(sortedPerformances[0...index])
                    let hits = performancesToDate.filter { $0.statusValue.isHit }.count
                    let hitRate = Double(hits) / Double(performancesToDate.count)
                    
                    return SkillProgressionPoint(
                        date: performance.session?.date ?? Date(),
                        skillName: skillName,
                        hitRate: hitRate,
                        difficulty: performance.skill?.difficulty ?? "Unknown"
                    )
                }
        }
    }
    
    nonisolated private func createEmptyCompetitiveMetrics() -> AthleteCompetitiveMetrics {
        return AthleteCompetitiveMetrics(
            seasonAttempts: 0,
            seasonHits: 0,
            seasonDeductions: 0,
            seasonsPlayed: 0,
            bestHitRateInSession: 0,
            mostAttemptsInSession: 0,
            longestHitStreak: 0,
            bestPerformanceDate: nil,
            teamRankHitRate: 1,
            teamRankConsistency: 1,
            teamRankWorkload: 1,
            valorRating: 0,
            clutchRating: 0,
            versatilityScore: 0,
            leadershipScore: 0
        )
    }
    
    nonisolated private func calculateLongestHitStreak(from performances: Set<SkillPerformance>) -> Int {
        let sortedPerformances = performances.sorted { 
            ($0.session?.date ?? Date.distantPast) < ($1.session?.date ?? Date.distantPast) 
        }
        
        var currentStreak = 0
        var maxStreak = 0
        
        for performance in sortedPerformances {
            if performance.statusValue.isHit {
                currentStreak += 1
                maxStreak = max(maxStreak, currentStreak)
            } else {
                currentStreak = 0
            }
        }
        
        return maxStreak
    }
    
    nonisolated private func calculateValorRating(performances: Set<SkillPerformance>, attempts: Int, hits: Int) -> Double {
        guard attempts > 0 else { return 0 }
        
        let hitRate = Double(hits) / Double(attempts)
        let attemptMultiplier = min(Double(attempts) / 100.0, 2.0) // Bonus for high volume
        
        return (hitRate * 100) * attemptMultiplier
    }
    
    nonisolated private func calculateVersatilityScore(for athlete: Athlete) -> Double {
        guard let skills = athlete.skills as? Set<Skill> else { return 0 }
        
        let skillTypes = Set(skills.compactMap { determineSkillType($0.name ?? "") })
        return Double(skillTypes.count) * 20 // Max 100 for 5 types
    }
    
    nonisolated private func calculateLeadershipScore(for athlete: Athlete, team: Team) -> Double {
        // Calculate leadership score based on performance consistency, tenure, and team role
        var score = 0.0
        
        // Base score from performance consistency (0-40 points)
        if let performances = athlete.performances as? Set<SkillPerformance>, !performances.isEmpty {
            let consistency = calculateConsistency(from: performances)
            score += consistency * 40
        }
        
        // Tenure bonus (0-30 points) - athletes with more performances get higher scores
        if let performances = athlete.performances as? Set<SkillPerformance> {
            let performanceCount = performances.count
            let tenureScore = min(Double(performanceCount) / 100.0, 1.0) * 30
            score += tenureScore
        }
        
        // Team role bonus (0-30 points) - stunt group leadership roles
        if let stuntGroups = CoreDataSafetyUtils.safeGetObjects(athlete.stuntGroupsAsFlyer, as: StuntGroup.self) {
            score += min(Double(stuntGroups.count) * 10, 30) // Flyer roles
        }
        if let stuntGroups = CoreDataSafetyUtils.safeGetObjects(athlete.stuntGroupsAsMainBase, as: StuntGroup.self) {
            score += min(Double(stuntGroups.count) * 8, 20) // Main base roles
        }
        
        return min(score, 100.0)
    }
    
    // MARK: - Helper Methods
    
    nonisolated private func calculateSkillCounts(for athlete: Athlete) -> (stunt: Int, tumbling: Int, jump: Int, pyramid: Int) {
        guard let skills = athlete.skills as? Set<Skill> else {
            return (stunt: 0, tumbling: 0, jump: 0, pyramid: 0)
        }
        
        var stuntCount = 0
        var tumblingCount = 0
        var jumpCount = 0
        var pyramidCount = 0
        
        for skill in skills {
            guard CoreDataSafetyUtils.isValidObject(skill) else { continue }
            let skillName = skill.name ?? ""
            let sectionName = skill.sectionName ?? ""
            
            if Self.isStuntSkill(skillName) {
                if let stuntGroups = CoreDataSafetyUtils.safeGetObjects(skill.stuntGroups, as: StuntGroup.self) {
                    stuntCount += stuntGroups.count
                }
            } else if Self.isTumblingSkill(skillName) {
                tumblingCount += 1
            } else if Self.isJumpSkill(skillName) {
                jumpCount += 1
            } else if Self.isPyramidSkill(sectionName) {
                pyramidCount += 1
            }
        }
        
        return (stunt: stuntCount, tumbling: tumblingCount, jump: jumpCount, pyramid: pyramidCount)
    }
    
    nonisolated private func categorizePerformances(_ performances: Set<SkillPerformance>) -> (stunt: Set<SkillPerformance>, tumbling: Set<SkillPerformance>, jump: Set<SkillPerformance>, pyramid: Set<SkillPerformance>) {
        var stunt: Set<SkillPerformance> = []
        var tumbling: Set<SkillPerformance> = []
        var jump: Set<SkillPerformance> = []
        var pyramid: Set<SkillPerformance> = []
        
        for performance in performances {
            let skillName = performance.displaySkillName
            let sectionName = performance.skill?.sectionName ?? ""
            
            if Self.isStuntSkill(skillName) {
                stunt.insert(performance)
            } else if Self.isTumblingSkill(skillName) {
                tumbling.insert(performance)
            } else if Self.isJumpSkill(skillName) {
                jump.insert(performance)
            } else if Self.isPyramidSkill(sectionName) {
                pyramid.insert(performance)
            }
        }
        
        return (stunt: stunt, tumbling: tumbling, jump: jump, pyramid: pyramid)
    }
    
    nonisolated private func calculateTeamRanking(for athlete: Athlete, team: Team, metric: RankingMetric) -> Int {
        guard let allAthletes = team.athletes as? Set<Athlete>, allAthletes.count > 1 else { return 1 }
        
        let sortedAthletes = allAthletes.sorted { a, b in
            getMetricValue(for: a, metric: metric) > getMetricValue(for: b, metric: metric)
        }
        
        return (sortedAthletes.firstIndex { $0.objectID == athlete.objectID } ?? 0) + 1
    }
    
    nonisolated private func getMetricValue(for athlete: Athlete, metric: RankingMetric) -> Double {
        switch metric {
        case .hitRate:
            guard let performances = athlete.performances as? Set<SkillPerformance>, !performances.isEmpty else { return 0 }
            let hits = performances.filter { $0.statusValue.isHit }.count
            return Double(hits) / Double(performances.count)
        case .consistency:
            guard let performances = athlete.performances as? Set<SkillPerformance> else { return 0 }
            return calculateConsistency(from: performances)
        case .workload:
            guard let skills = athlete.skills as? Set<Skill> else { return 0 }
            return Double(skills.count)
        }
    }
    
    nonisolated private func calculateSeasonsPlayed(for athlete: Athlete) -> Int {
        // Calculate seasons based on performance data
        guard let performances = athlete.performances as? Set<SkillPerformance> else { return 1 }
        
        let sessionDates = Set(performances.compactMap { $0.session?.date })
        let sortedDates = sessionDates.sorted()
        
        guard !sortedDates.isEmpty else { return 1 }
        
        // Simple heuristic: if performances span more than 6 months, count as multiple seasons
        let timeSpan = sortedDates.last!.timeIntervalSince(sortedDates.first!)
        let monthsSpan = timeSpan / (30 * 24 * 60 * 60) // Approximate months
        
        return max(1, Int(monthsSpan / 6) + 1)
    }
    
    nonisolated private func calculateSkillImprovementTrend(skillPerformances: [SkillPerformance]) -> Double {
        guard skillPerformances.count >= 3 else { return 0.0 }
        
        let sortedPerformances = skillPerformances.sorted { 
            ($0.session?.date ?? Date.distantPast) < ($1.session?.date ?? Date.distantPast) 
        }
        
        // Calculate hit rate for first half vs second half
        let midPoint = sortedPerformances.count / 2
        let firstHalf = Array(sortedPerformances.prefix(midPoint))
        let secondHalf = Array(sortedPerformances.suffix(midPoint))
        
        let firstHalfHitRate = firstHalf.isEmpty ? 0 : Double(firstHalf.filter { $0.statusValue.isHit }.count) / Double(firstHalf.count)
        let secondHalfHitRate = secondHalf.isEmpty ? 0 : Double(secondHalf.filter { $0.statusValue.isHit }.count) / Double(secondHalf.count)
        
        // Return improvement trend (-1 to 1, positive is improving)
        return max(-1, min(1, secondHalfHitRate - firstHalfHitRate))
    }
}

enum RankingMetric {
    case hitRate
    case consistency
    case workload
}
