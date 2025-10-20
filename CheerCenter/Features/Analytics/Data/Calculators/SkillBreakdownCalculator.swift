//
//  SkillBreakdownCalculator.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/5/25.
//

import CoreData
import Foundation

// Import required models and utilities
// Note: These imports will be resolved when the files are properly organized

/// Calculator for detailed skill-by-skill performance breakdown
struct SkillBreakdownCalculator {
    /// Calculate detailed breakdown of individual skill performances
    /// - Parameter athlete: The athlete to analyze
    /// - Returns: Comprehensive skill breakdown organized by category
    static func calculate(for athlete: Athlete) -> AthleteSkillBreakdown {
        guard let performances = athlete.performances as? Set<SkillPerformance> else {
            return AthleteSkillBreakdown(stuntBreakdown: [], tumblingBreakdown: [], jumpBreakdown: [], pyramidBreakdown: [])
        }
        let groupedPerformances = Dictionary(grouping: performances) { $0.displaySkillName }
        let stuntBreakdown = createSkillDetails(from: groupedPerformances, filter: { AthleteAnalyticsService.isStuntSkill($0) })
        let tumblingBreakdown = createSkillDetails(from: groupedPerformances, filter: { AthleteAnalyticsService.isTumblingSkill($0) })
        let jumpBreakdown = createSkillDetails(from: groupedPerformances, filter: { AthleteAnalyticsService.isJumpSkill($0) })
        let pyramidBreakdown = createSkillDetails(from: groupedPerformances, filter: { skillName in
            groupedPerformances[skillName]?.first?.skill?.sectionName?.lowercased().contains("pyramid") ?? false
        })
        return AthleteSkillBreakdown(
            stuntBreakdown: stuntBreakdown,
            tumblingBreakdown: tumblingBreakdown,
            jumpBreakdown: jumpBreakdown,
            pyramidBreakdown: pyramidBreakdown
        )
    }

    /// Create detailed performance information for skills matching the filter
    /// - Parameters:
    ///   - groupedPerformances: Performances grouped by skill name
    ///   - filter: Function to determine if a skill should be included
    /// - Returns: Array of detailed skill performance information
    private static func createSkillDetails(from groupedPerformances: [String: [SkillPerformance]], filter: (String) -> Bool) -> [SkillPerformanceDetail] {
        groupedPerformances.compactMap { skillName, performances in
            guard filter(skillName) else { return nil }
            let attempts = performances.count
            let hits = performances.filter { $0.statusValue.isHit }.count
            let deductions = performances.reduce(0.0) { $0 + max(Double($1.deductionValue), 0) }
            let hitRate = attempts > 0 ? Double(hits) / Double(attempts) : 0
            let lastPerformed = performances.compactMap { $0.session?.date }.max(by: <)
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

    /// Determine the type of skill based on its name
    /// - Parameter skillName: The name of the skill
    /// - Returns: String describing the skill type
    private static func determineSkillType(_ skillName: String) -> String {
        if AthleteAnalyticsService.isStuntSkill(skillName) { return "Stunt" }
        if AthleteAnalyticsService.isTumblingSkill(skillName) { return "Tumbling" }
        if AthleteAnalyticsService.isJumpSkill(skillName) { return "Jump" }
        if AthleteAnalyticsService.isTossSkill(skillName) { return "Toss" }
        return "Other"
    }

    /// Calculates skill improvement trend by comparing first half vs second half performance
    /// Returns a value between -1 and 1, where positive values indicate improvement
    /// - Parameter skillPerformances: Array of performances for a specific skill
    /// - Returns: Improvement trend value between -1 and 1
    private static func calculateSkillImprovementTrend(skillPerformances: [SkillPerformance]) -> Double {
        guard skillPerformances.count >= 3 else { return 0.0 }
        let sortedPerformances = skillPerformances.sorted { ($0.session?.date ?? Date()) < ($1.session?.date ?? Date()) }
        let midPoint = sortedPerformances.count / 2
        let firstHalf = Array(sortedPerformances.prefix(midPoint))
        let secondHalf = Array(sortedPerformances.suffix(midPoint))
        let firstHalfHitRate: Double = firstHalf.isEmpty ? 0.0 : Double(firstHalf.filter { $0.statusValue.isHit }.count) / Double(firstHalf.count)
        let secondHalfHitRate: Double = secondHalf.isEmpty ? 0.0 : Double(secondHalf.filter { $0.statusValue.isHit }.count) / Double(secondHalf.count)
        let improvementDifference: Double = secondHalfHitRate - firstHalfHitRate
        return max(-1.0, min(1.0, improvementDifference))
    }
}
