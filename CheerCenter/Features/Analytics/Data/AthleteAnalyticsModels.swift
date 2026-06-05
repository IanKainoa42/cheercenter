//
//  AthleteAnalyticsModels.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/5/25.
//

import CoreData
import Foundation
import SwiftUI

// MARK: - Athlete Performance Profile

/// Comprehensive performance analytics for an individual athlete
struct AthletePerformanceProfile: Identifiable {
    let id = UUID()
    // swiftlint:disable:next nsmanagedobjectid
    let athleteID: NSManagedObjectID
    let athleteName: String
    let workload: AthleteWorkload
    let performanceStats: AthletePerformanceStats
    let skillBreakdown: AthleteSkillBreakdown
    let trendsData: AthleteTrendsData
    let competitiveMetrics: AthleteCompetitiveMetrics
    
    /// Overall athlete rating (0-100)
    var overallRating: Double {
        AthleteAnalyticsService.calculateOverallRating(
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
        AthleteRole.determinePrimaryRole(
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
    let runThruCount: Int
    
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
        Double(totalHits) * 0.1 - totalDeductions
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
        case .mastered: return AppConfiguration.Colors.success
        case .proficient: return AppConfiguration.Colors.info
        case .developing: return AppConfiguration.Colors.warning
        case .struggling: return AppConfiguration.Colors.error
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

        if skillName.localizedCaseInsensitiveContains("sequence") || skillName.localizedCaseInsensitiveContains("connected") {
            return .connected
        } else if skillName.localizedCaseInsensitiveContains("formation") {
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
        case .excellent: return AppConfiguration.Colors.success
        case .good: return AppConfiguration.Colors.info
        case .average: return AppConfiguration.Colors.warning
        case .concerningDecline: return AppConfiguration.Colors.error
        case .needsImprovement: return AppConfiguration.Colors.warning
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
        AthleteAnalyticsService.calculateMVPProbability(
            bestHitRate: bestHitRateInSession,
            teamRankConsistency: teamRankConsistency,
            seasonAttempts: seasonAttempts,
            leadershipScore: leadershipScore
        )
    }
}

// MARK: - Ranking Metric

enum RankingMetric {
    case hitRate
    case consistency
    case workload
}
