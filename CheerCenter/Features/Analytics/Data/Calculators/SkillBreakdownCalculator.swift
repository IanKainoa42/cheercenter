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

        // Optimization: Sort all performances once by date upfront
        // This avoids O(N log N) sorting for each skill group in trend calculation
        // ⚡ Bolt: Use Schwartzian transform to map Core Data relationships once (O(N))
        // instead of repeatedly accessing them during the O(N log N) sort comparisons.
        let now = Date()
        let sortedPerformances = performances
            .map { ($0, $0.session?.date ?? now) }
            .sorted { $0.1 < $1.1 }
            .map { $0.0 }

        // ⚡ Bolt: Single pass aggregation instead of Dictionary(grouping:) + array mapping
        var groupedPerformances: [String: [SkillPerformance]] = [:]
        for performance in sortedPerformances {
            groupedPerformances[performance.displaySkillName, default: []].append(performance)
        }

        // Iterate through each skill group
        for (skillName, skillPerformances) in groupedPerformances {
            var hits = 0
            var deductions = 0.0
            var maxDate: Date?

            // Trend calculation variables
            let count = skillPerformances.count
            let midPoint = count / 2
            var firstHalfHits = 0
            var secondHalfHits = 0

            // Single pass calculation over performances
            // Using enumerated() to track index for trend analysis
            for (index, performance) in skillPerformances.enumerated() {
                let isHit = performance.statusValue.isHit
                if isHit {
                    hits += 1

                    // Logic to track hits in first and second halves for trend
                    if count >= 3 {
                        if index < midPoint {
                            firstHalfHits += 1
                        } else if index >= (count - midPoint) {
                            secondHalfHits += 1
                        }
                    }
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

            let attempts = count
            let hitRate = attempts > 0 ? Double(hits) / Double(attempts) : 0

            // Calculate trend efficiently without re-sorting or extra iterations
            var improvementTrend: Double = 0.0
            if count >= 3 {
                let firstHalfHitRate = midPoint > 0 ? Double(firstHalfHits) / Double(midPoint) : 0.0
                let secondHalfHitRate = midPoint > 0 ? Double(secondHalfHits) / Double(midPoint) : 0.0
                let improvementDifference = secondHalfHitRate - firstHalfHitRate
                improvementTrend = max(-1.0, min(1.0, improvementDifference))
            }

            let detail = SkillPerformanceDetail(
                skillName: skillName,
                skillType: determineSkillType(skillName),
                difficulty: skillPerformances.first?.skill?.difficulty ?? "Unknown",
                attempts: attempts,
                hits: hits,
                deductions: deductions,
                hitRate: hitRate,
                lastPerformed: maxDate,
                improvementTrend: improvementTrend
            )

            // Categorize into appropriate lists
            // Note: A skill can theoretically belong to multiple categories if the definitions overlap
            if OfficialSkillsData.shared.isStuntSkillName(skillName) {
                stuntBreakdown.append(detail)
            }
            if OfficialSkillsData.shared.isTumblingSkillName(skillName) {
                tumblingBreakdown.append(detail)
            }
            if OfficialSkillsData.shared.isJumpSkillName(skillName) {
                jumpBreakdown.append(detail)
            }

            // Pyramid check (based on section name)
            if let sectionName = skillPerformances.first?.skill?.sectionName,
               sectionName.localizedCaseInsensitiveContains("pyramid") {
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
        if OfficialSkillsData.shared.isStuntSkillName(skillName) { return "Stunt" }
        if OfficialSkillsData.shared.isTumblingSkillName(skillName) { return "Tumbling" }
        if OfficialSkillsData.shared.isJumpSkillName(skillName) { return "Jump" }
        if OfficialSkillsData.shared.isTossSkillName(skillName) { return "Toss" }
        return "Other"
    }
}
