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

        // ⚡ Bolt: Consolidate multiple O(N) traversals into a single contiguous loop
        var hits = 0
        var totalDeductions = 0.0
        for performance in performances {
            if performance.statusValue.isHit {
                hits += 1
            }
            totalDeductions += max(performance.deductionValue, 0)
        }

        let hitRate = totalAttempts > 0 ? Double(hits) / Double(totalAttempts) : 0
        let averageDeduction = totalAttempts > 0 ? totalDeductions / Double(totalAttempts) : 0

        // ⚡ Bolt: Extract Date() initialization outside the sorted closure to prevent
        // O(N log N) system calls and ensure stable weak ordering for fallback dates.
        let fallbackDate = Date()
        // Determine recent form based on last 5 sessions
        let recentPerformances = performances.sorted {
            ($0.session?.date ?? fallbackDate) > ($1.session?.date ?? fallbackDate)
        }.prefix(min(10, performances.count))

        // ⚡ Bolt: Use native for loop on array prefix to prevent intermediate Array allocation and abstraction overhead
        var recentHits = 0
        for performance in recentPerformances where performance.statusValue.isHit { recentHits += 1 }
        let recentHitRate = !recentPerformances.isEmpty ? Double(recentHits) / Double(recentPerformances.count) : 0

        let recentForm: RecentFormStatus
        switch recentHitRate {
        case 0.9...: recentForm = .excellent
        case 0.75..<0.9: recentForm = .good
        case 0.6..<0.75: recentForm = .average
        case 0.4..<0.6: recentForm = .concerningDecline
        default: recentForm = .needsImprovement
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
            let skillName = assignment.skillName
            if OfficialSkillsData.shared.isStuntSkillName(skillName) {
                stuntCount += 1
            } else if OfficialSkillsData.shared.isTumblingSkillName(skillName) {
                tumblingCount += 1
            } else if OfficialSkillsData.shared.isJumpSkillName(skillName) {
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

        // ⚡ Bolt: Single pass aggregation instead of Dictionary(grouping:)
        var stats: [String: (attempts: Int, hits: Int)] = [:]
        for performance in performances {
            let name = performance.displaySkillName
            var current = stats[name] ?? (attempts: 0, hits: 0)
            current.attempts += 1
            if performance.statusValue.isHit { current.hits += 1 }
            stats[name] = current
        }

        var topSkills: [TopSkillPerformance] = []
        for (skillName, stat) in stats {
            if stat.attempts >= 2 {
                let hitRate = Double(stat.hits) / Double(stat.attempts)
                topSkills.append(TopSkillPerformance(
                    skillName: skillName,
                    attempts: stat.attempts,
                    hits: stat.hits,
                    hitRate: hitRate
                ))
            }
        }
        
        topSkills.sort { $0.hitRate > $1.hitRate }
        return Array(topSkills.prefix(limit))
    }

    /// Get skills that need improvement
    static func getSkillsNeedingImprovement(for athlete: Athlete, limit: Int = 3) -> [TopSkillPerformance] {
        guard let performances = athlete.performances as? Set<SkillPerformance> else { return [] }

        // ⚡ Bolt: Single pass aggregation instead of Dictionary(grouping:)
        var stats: [String: (attempts: Int, hits: Int)] = [:]
        for performance in performances {
            let name = performance.displaySkillName
            var current = stats[name] ?? (attempts: 0, hits: 0)
            current.attempts += 1
            if performance.statusValue.isHit { current.hits += 1 }
            stats[name] = current
        }

        var worstSkills: [TopSkillPerformance] = []
        for (skillName, stat) in stats {
            if stat.attempts >= 3 {
                let hitRate = Double(stat.hits) / Double(stat.attempts)
                
                if hitRate < 0.7 {
                    worstSkills.append(TopSkillPerformance(
                        skillName: skillName,
                        attempts: stat.attempts,
                        hits: stat.hits,
                        hitRate: hitRate
                    ))
                }
            }
        }
        
        worstSkills.sort { $0.hitRate < $1.hitRate }
        return Array(worstSkills.prefix(limit))
    }

    /// Calculate workload intensity
    static func getWorkloadIntensity(assignments: [SkillAssignment]) -> Double {
        let maxReasonableSkills = 15.0
        return min(Double(assignments.count) / maxReasonableSkills, 1.0)
    }

    /// Calculate skill assignment stats
    static func getSkillAssignmentStats(assignments: [SkillAssignment]) -> AthleteSkillStats {
        let sections = Set(assignments.lazy.map { $0.sectionName }).sorted()
        let totalSkills = assignments.count
        // ⚡ Bolt: Use native loop for memory-efficient iteration over assignments
        var sequenceSkills = 0
        for assignment in assignments where assignment.isSequence { sequenceSkills += 1 }

        return AthleteSkillStats(
            totalSkills: totalSkills,
            sections: sections,
            sequenceSkills: sequenceSkills
        )
    }
}
