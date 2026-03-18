import CoreData
import Foundation
import SwiftUI

/// Stateless calculator for athlete analytics and performance metrics.
/// Designed to be used from any thread/context, provided Core Data objects are accessed safely on their context.
struct AthleteAnalyticsCalculator {
    /// Get quick performance summary for an athlete
    static func getPerformanceSummary(for athlete: Athlete) -> AthleteQuickStats {
        guard let performances = athlete.performances as? Set<SkillPerformance> else {
            return AthleteQuickStats(totalAttempts: 0, hitRate: 0, averageDeduction: 0, recentForm: "No Data")
        }

        let totalAttempts = performances.count
        // ⚡ Bolt: Use .lazy.filter to prevent O(N) intermediate array allocation during hit counting
        // Impact: Reduces memory pressure during analytics calculations for athletes with many performances
        let hits = performances.lazy.filter { $0.statusValue.isHit }.count
        let hitRate = totalAttempts > 0 ? Double(hits) / Double(totalAttempts) : 0
        let totalDeductions = performances.reduce(0.0) { $0 + max($1.deductionValue, 0) }
        let averageDeduction = totalAttempts > 0 ? totalDeductions / Double(totalAttempts) : 0

        // Determine recent form based on last 5 sessions
        let recentPerformances = performances.sorted {
            ($0.session?.date ?? Date()) > ($1.session?.date ?? Date())
        }.prefix(min(10, performances.count))

        // ⚡ Bolt: Use .lazy.filter on array prefix to prevent intermediate Array allocation
        let recentHits = recentPerformances.lazy.filter { $0.statusValue.isHit }.count
        let recentHitRate = !recentPerformances.isEmpty ? Double(recentHits) / Double(recentPerformances.count) : 0

        let recentForm: String
        switch recentHitRate {
        case 0.9...: recentForm = "Excellent"
        case 0.75..<0.9: recentForm = "Good"
        case 0.6..<0.75: recentForm = "Average"
        case 0.4..<0.6: recentForm = "Declining"
        default: recentForm = "Struggling"
        }

        return AthleteQuickStats(
            totalAttempts: totalAttempts,
            hitRate: hitRate,
            averageDeduction: averageDeduction,
            recentForm: recentForm
        )
    }

    /// Get athlete's primary role based on skill assignments
    static func getPrimaryRole(for athlete: Athlete, skillAssignments: [SkillAssignment]) -> String {
        var stuntCount = 0
        var tumblingCount = 0
        var jumpCount = 0

        for assignment in skillAssignments {
            let skillName = assignment.skillName.uppercased()
            if skillName.contains("STUNT") || skillName.contains("CUPIE") || skillName.contains("LIBERTY") {
                stuntCount += 1
            } else if skillName.contains("TUMBLING") || skillName.contains("HANDSPRING") || skillName.contains("FLIP") {
                tumblingCount += 1
            } else if skillName.contains("JUMP") || skillName.contains("TOE TOUCH") {
                jumpCount += 1
            }
        }

        if stuntCount > max(tumblingCount, jumpCount) && stuntCount > 0 {
            // Check stunt group positions to determine specific role
            // Use safe relationship access to prevent Core Data crashes
            if CoreDataSafetyUtils.isValidObject(athlete) {
                if CoreDataSafetyUtils.safeGetRelationshipCount(athlete.stuntGroupsAsFlyer) > 0 { return "Flyer" }
                if CoreDataSafetyUtils.safeGetRelationshipCount(athlete.stuntGroupsAsMainBase) > 0 { return "Main Base" }
                if CoreDataSafetyUtils.safeGetRelationshipCount(athlete.stuntGroupsAsSideBase) > 0 { return "Side Base" }
                if CoreDataSafetyUtils.safeGetRelationshipCount(athlete.stuntGroupsAsSpotter) > 0 { return "Spotter" }
            }
            return "Stunt Specialist"
        } else if tumblingCount > max(stuntCount, jumpCount) && tumblingCount > 0 {
            return "Tumbling Specialist"
        } else if jumpCount > max(stuntCount, tumblingCount) && jumpCount > 0 {
            return "Jump Specialist"
        } else {
            return "All-Around"
        }
    }

    /// Get athlete's top skills by performance
    static func getTopPerformingSkills(for athlete: Athlete, limit: Int = 3) -> [TopSkillPerformance] {
        guard let performances = athlete.performances as? Set<SkillPerformance> else { return [] }

        // Group by skill name
        let groupedPerformances = Dictionary(grouping: performances) { $0.displaySkillName }

        let rankedSkills: [TopSkillPerformance] = groupedPerformances.compactMap { entry in
            let skillName = entry.key
            let skillPerformances = entry.value
            let attempts = skillPerformances.count
            guard attempts >= 2 else { return nil } // Only include skills with multiple attempts

            // ⚡ Bolt: Use .lazy.filter for O(1) allocation during dictionary grouping iterations
            let hits = skillPerformances.lazy.filter { $0.statusValue.isHit }.count
            let hitRate = Double(hits) / Double(attempts)

            return TopSkillPerformance(
                skillName: skillName,
                attempts: attempts,
                hits: hits,
                hitRate: hitRate
            )
        }
        let topSkills = rankedSkills
            .sorted { $0.hitRate > $1.hitRate }
            .prefix(limit)

        return Array(topSkills)
    }

    /// Get skills that need improvement
    static func getSkillsNeedingImprovement(for athlete: Athlete, limit: Int = 3) -> [TopSkillPerformance] {
        guard let performances = athlete.performances as? Set<SkillPerformance> else { return [] }

        let groupedPerformances = Dictionary(grouping: performances) { $0.displaySkillName }

        let rankedSkills: [TopSkillPerformance] = groupedPerformances.compactMap { entry in
            let skillName = entry.key
            let skillPerformances = entry.value
            let attempts = skillPerformances.count
            guard attempts >= 3 else { return nil } // Only include skills with multiple attempts

            let hits = skillPerformances.lazy.filter { $0.statusValue.isHit }.count
            let hitRate = Double(hits) / Double(attempts)

            // Only return skills with concerning hit rates
            guard hitRate < 0.7 else { return nil }

            return TopSkillPerformance(
                skillName: skillName,
                attempts: attempts,
                hits: hits,
                hitRate: hitRate
            )
        }
        let worstSkills = rankedSkills
            .sorted { $0.hitRate < $1.hitRate } // Worst first
            .prefix(limit)

        return Array(worstSkills)
    }

    /// Calculate workload intensity
    static func getWorkloadIntensity(assignments: [SkillAssignment]) -> Double {
        let maxReasonableSkills = 15.0
        return min(Double(assignments.count) / maxReasonableSkills, 1.0)
    }

    /// Calculate skill assignment stats
    static func getSkillAssignmentStats(assignments: [SkillAssignment]) -> AthleteSkillStats {
        let sections = Set(assignments.map { $0.sectionName }).sorted()
        let totalSkills = assignments.count
        // ⚡ Bolt: Use .lazy.filter for memory-efficient iteration over assignments
        let sequenceSkills = assignments.lazy.filter { $0.isSequence }.count

        return AthleteSkillStats(
            totalSkills: totalSkills,
            sections: sections,
            sequenceSkills: sequenceSkills
        )
    }
}
