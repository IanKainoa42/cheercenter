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

        // Single pass categorization
        var stuntBreakdown: [SkillPerformanceDetail] = []
        var tumblingBreakdown: [SkillPerformanceDetail] = []
        var jumpBreakdown: [SkillPerformanceDetail] = []
        var pyramidBreakdown: [SkillPerformanceDetail] = []

        let groupedPerformances = Dictionary(grouping: performances) { $0.displaySkillName }

        // Iterate through each skill group
        for (skillName, skillPerformances) in groupedPerformances {
            var hits = 0
            var deductions = 0.0
            var maxDate: Date?

            // Single pass calculation over performances
            for performance in skillPerformances {
                if performance.statusValue.isHit {
                    hits += 1
                }
                deductions += max(Double(performance.deductionValue), 0)

                if let date = performance.session?.date {
                    if let currentMax = maxDate {
                        if date > currentMax {
                            maxDate = date
                        }
                    } else {
                        maxDate = date
                    }
                }
            }

            let attempts = skillPerformances.count
            let hitRate = attempts > 0 ? Double(hits) / Double(attempts) : 0

            let detail = SkillPerformanceDetail(
                skillName: skillName,
                skillType: determineSkillType(skillName),
                difficulty: skillPerformances.first?.skill?.difficulty ?? "Unknown",
                attempts: attempts,
                hits: hits,
                deductions: deductions,
                hitRate: hitRate,
                lastPerformed: maxDate,
                improvementTrend: calculateSkillImprovementTrend(skillPerformances: skillPerformances)
            )

            // Categorize into appropriate lists
            // Note: A skill can theoretically belong to multiple categories if the definitions overlap
            if AthleteAnalyticsService.isStuntSkill(skillName) {
                stuntBreakdown.append(detail)
            }
            if AthleteAnalyticsService.isTumblingSkill(skillName) {
                tumblingBreakdown.append(detail)
            }
            if AthleteAnalyticsService.isJumpSkill(skillName) {
                jumpBreakdown.append(detail)
            }

            // Pyramid check (based on section name)
            if let sectionName = skillPerformances.first?.skill?.sectionName,
               sectionName.lowercased().contains("pyramid") {
                pyramidBreakdown.append(detail)
            }
        }

        // Sort all lists by hit rate descending
        stuntBreakdown.sort { $0.hitRate > $1.hitRate }
        tumblingBreakdown.sort { $0.hitRate > $1.hitRate }
        jumpBreakdown.sort { $0.hitRate > $1.hitRate }
        pyramidBreakdown.sort { $0.hitRate > $1.hitRate }

        return AthleteSkillBreakdown(
            stuntBreakdown: stuntBreakdown,
            tumblingBreakdown: tumblingBreakdown,
            jumpBreakdown: jumpBreakdown,
            pyramidBreakdown: pyramidBreakdown
        )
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
