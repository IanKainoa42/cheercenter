//
//  PerformanceCalculator.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/5/25.
//

import CoreData
import Foundation
// Optimization: Using .lazy.filter avoids intermediate array allocations during O(N) counts.


// Import required models and utilities
// Note: These imports will be resolved when the files are properly organized

/// Calculator for comprehensive performance statistics and metrics
struct PerformanceCalculator {
    // MARK: - Private Supporting Types
    
    private struct SkillCounts {
        let stunt: Int
        let tumbling: Int
        let jump: Int
        let pyramid: Int
    }
    
    private struct CategorizedPerformances {
        let stunt: Set<SkillPerformance>
        let tumbling: Set<SkillPerformance>
        let jump: Set<SkillPerformance>
        let pyramid: Set<SkillPerformance>
    }
    
    // MARK: - Main Calculation Method
    
    /// Calculate comprehensive performance statistics for an athlete
    /// - Parameter athlete: The athlete to analyze
    /// - Returns: Detailed performance statistics including hit rates, consistency, and improvement trends
    static func calculate(for athlete: Athlete) -> AthletePerformanceStats {
        guard let performances = athlete.performances as? Set<SkillPerformance> else {
            return createEmptyPerformanceStats()
        }

        let totalAttempts = performances.count

        // ⚡ Bolt: Consolidate multiple O(N) traversals (.filter.count, .reduce) into a single pass
        var hits = 0
        var totalDeductions = 0.0
        var majorFaults = 0

        for perf in performances {
            if perf.statusValue.isHit {
                hits += 1
            }
            if perf.statusValue.isMajorFault {
                majorFaults += 1
            }
            totalDeductions += max(perf.deductionValue, 0)
        }

        let minorFaults = totalAttempts - hits - majorFaults

        // Count distinct run-thrus (practice sessions)
        let distinctSessions = Set(performances.compactMap { $0.session?.objectID })
        let runThruCount = distinctSessions.count

        let skillCounts: SkillCounts = calculateSkillCounts(for: athlete)
        let categorizedPerformances: CategorizedPerformances = categorizePerformances(performances)

        let stuntStats = calculateCategoryStats(categorizedPerformances.stunt, skillCount: skillCounts.stunt)
        let tumblingStats = calculateCategoryStats(categorizedPerformances.tumbling, skillCount: skillCounts.tumbling)
        let jumpStats = calculateCategoryStats(categorizedPerformances.jump, skillCount: skillCounts.jump)
        let pyramidStats = calculateCategoryStats(categorizedPerformances.pyramid, skillCount: skillCounts.pyramid)

        let hitRate = totalAttempts > 0 ? Double(hits) / Double(totalAttempts) : 0
        let avgDeduction = totalAttempts > 0 ? totalDeductions / Double(totalAttempts) : 0

        // ⚡ Bolt: Use Schwartzian transform to map Core Data relationships once (O(N))
        let fallback = Date.distantPast
        let sortedPerformances = performances
            .map { ($0, $0.session?.date ?? fallback) }
            .sorted { $0.1 < $1.1 }
            .map { $0.0 }

        let consistency = calculateConsistency(from: performances)
        let clutchFactor = calculateClutchFactor(from: sortedPerformances)
        let improvementRate = calculateImprovementRate(from: sortedPerformances)

        return AthletePerformanceStats(
            totalAttempts: totalAttempts,
            totalHits: hits,
            totalDeductions: totalDeductions,
            majorFaults: majorFaults,
            minorFaults: minorFaults,
            runThruCount: runThruCount,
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
    
    // MARK: - Shared Mathematical Utilities

    /// Calculates a linear regression slope from an array of y-values
    static func calculateLinearRegressionSlope(yValues: [Double]) -> Double {
        guard yValues.count >= 2 else { return 0.0 }
        let sampleCount = Double(yValues.count)
        var sumX = 0.0
        var sumY = 0.0
        var sumXY = 0.0
        var sumX2 = 0.0

        for (index, y) in yValues.enumerated() {
            let x = Double(index)
            sumX += x
            sumY += y
            sumXY += x * y
            sumX2 += x * x
        }

        return (sampleCount * sumXY - sumX * sumY) / (sampleCount * sumX2 - sumX * sumX)
    }

    /// Calculates consistency based on variance from mean
    static func calculateConsistencyScore(yValues: [Double]) -> Double {
        guard yValues.count > 1 else { return 1.0 }
        let count = Double(yValues.count)
        // ⚡ Bolt: Replace multiple O(N) reductions with a single O(N) pass calculating sum and sum of squares
        var sum = 0.0
        var sumSquares = 0.0
        for y in yValues {
            sum += y
            sumSquares += y * y
        }
        let mean = sum / count
        let variance = max(0.0, (sumSquares / count) - (mean * mean))
        return max(0, 1.0 - sqrt(variance))
    }

    // MARK: - Consistency Analysis
    
    /// Extracts chronological hit rates per session from a sorted array of performances
    /// - Parameter sortedPerformances: Array of performances sorted by date
    /// - Returns: An array of hit rates (Double between 0 and 1) for each distinct session
    static func extractSessionHitRates(from sortedPerformances: [SkillPerformance]) -> [Double] {
        var hitRates: [Double] = []
        var currentSessionDate: Date? = nil
        var sessionAttempts = 0
        var sessionHits = 0

        for performance in sortedPerformances {
            let date = performance.session?.date ?? Date()

            if currentSessionDate != date {
                if sessionAttempts > 0 {
                    hitRates.append(Double(sessionHits) / Double(sessionAttempts))
                }
                currentSessionDate = date
                sessionAttempts = 0
                sessionHits = 0
            }

            sessionAttempts += 1
            if performance.statusValue.isHit {
                sessionHits += 1
            }
        }

        if sessionAttempts > 0 {
            hitRates.append(Double(sessionHits) / Double(sessionAttempts))
        }

        return hitRates
    }

    /// Calculate performance consistency across sessions
    /// - Parameter performances: Set of all performances to analyze
    /// - Returns: Consistency score between 0 and 1, where 1 is perfectly consistent
    static func calculateConsistency(from performances: Set<SkillPerformance>) -> Double {
        // ⚡ Bolt: Use Schwartzian transform to map Core Data relationships once
        let fallback = Date.distantPast
        let sortedPerformances = performances
            .map { ($0, $0.session?.date ?? fallback) }
            .sorted { $0.1 < $1.1 }
            .map { $0.0 }

        let hitRates = extractSessionHitRates(from: sortedPerformances)
        return calculateConsistencyScore(yValues: hitRates)
    }
    
    // MARK: - Clutch Performance Analysis
    
    /// Calculate clutch factor - performance under pressure (late in sessions)
    /// - Parameter sortedPerformances: Array of performances sorted by date to analyze
    /// - Returns: Clutch factor between 0 and 1, where higher values indicate better late performance
    static func calculateClutchFactor(from sortedPerformances: [SkillPerformance]) -> Double {
        guard sortedPerformances.count >= 4 else { return 0.5 }
        let splitPoint = max(1, sortedPerformances.count / 4)
        // ⚡ Bolt: Use .prefix and .suffix to prevent intermediate Array allocation
        let earlyPerformances = sortedPerformances.prefix(splitPoint)
        let latePerformances = sortedPerformances.suffix(splitPoint)
        // ⚡ Bolt: Replace lazy filter counts with single loops over ArraySlice avoiding multiple abstraction overhead
        var earlyHits = 0
        for perf in earlyPerformances where perf.statusValue.isHit { earlyHits += 1 }
        let earlyHitRate: Double = earlyPerformances.isEmpty ? 0.0 : Double(earlyHits) / Double(earlyPerformances.count)

        var lateHits = 0
        for perf in latePerformances where perf.statusValue.isHit { lateHits += 1 }
        let lateHitRate: Double = latePerformances.isEmpty ? 0.0 : Double(lateHits) / Double(latePerformances.count)
        let clutchDifference: Double = lateHitRate - earlyHitRate + 0.5
        return max(0, min(1, clutchDifference))
    }
    
    // MARK: - Private Helper Methods
    
    private static func calculateSkillCounts(for athlete: Athlete) -> SkillCounts {
        guard let skills = athlete.skills as? Set<Skill> else { return SkillCounts(stunt: 0, tumbling: 0, jump: 0, pyramid: 0) }
        var stuntCount = 0, tumblingCount = 0, jumpCount = 0, pyramidCount = 0

        for skill in skills {
            guard CoreDataSafetyUtils.isValidObject(skill) else { continue }
            let skillName = skill.name ?? ""
            let sectionName = skill.sectionName ?? ""

            if skill.isStuntOrToss {
                if let stuntGroups = CoreDataSafetyUtils.safeGetObjects(skill.stuntGroups, as: StuntGroup.self) {
                    stuntCount += stuntGroups.count
                }
            } else if OfficialSkillsData.shared.isTumblingSkillName(skillName) {
                tumblingCount += 1
            } else if OfficialSkillsData.shared.isJumpSkillName(skillName) {
                jumpCount += 1
            } else if sectionName.localizedCaseInsensitiveContains("pyramid") {
                pyramidCount += 1
            }
        }

        return SkillCounts(stunt: stuntCount, tumbling: tumblingCount, jump: jumpCount, pyramid: pyramidCount)
    }

    private static func categorizePerformances(_ performances: Set<SkillPerformance>) -> CategorizedPerformances {
        var stunt: Set<SkillPerformance> = []
        var tumbling: Set<SkillPerformance> = []
        var jump: Set<SkillPerformance> = []
        var pyramid: Set<SkillPerformance> = []

        for performance in performances {
            let skillName = performance.displaySkillName
            let sectionName = performance.skill?.sectionName ?? ""

            if let skill = performance.skill, skill.isStuntOrToss {
                stunt.insert(performance)
            } else if OfficialSkillsData.shared.isStuntSkillName(skillName) { // Fallback if no skill object
                stunt.insert(performance)
            } else if OfficialSkillsData.shared.isTumblingSkillName(skillName) {
                tumbling.insert(performance)
            } else if OfficialSkillsData.shared.isJumpSkillName(skillName) {
                jump.insert(performance)
            } else if sectionName.localizedCaseInsensitiveContains("pyramid") {
                pyramid.insert(performance)
            }
        }

        return CategorizedPerformances(stunt: stunt, tumbling: tumbling, jump: jump, pyramid: pyramid)
    }

    private static func calculateCategoryStats(_ performances: Set<SkillPerformance>, skillCount: Int) -> CategoryPerformanceStats {
        let attempts = performances.count

        // ⚡ Bolt: Consolidate multiple O(N) traversals into a single pass
        var hits = 0
        var deductions = 0.0

        for perf in performances {
            if perf.statusValue.isHit {
                hits += 1
            }
            deductions += max(perf.deductionValue, 0)
        }

        return CategoryPerformanceStats(attempts: attempts, hits: hits, deductions: deductions, skillsInCategory: skillCount)
    }

    /// Calculates improvement rate using linear regression analysis
    /// Returns a value between 0 and 1, where higher values indicate better improvement trends
    private static func calculateImprovementRate(from sortedPerformances: [SkillPerformance]) -> Double {
        guard sortedPerformances.count >= 3 else { return 0.0 }

        // ⚡ Bolt: Use shared session hit rate extraction to avoid O(N) duplication
        let hitRates = extractSessionHitRates(from: sortedPerformances)

        guard hitRates.count >= 2 else { return 0.0 }
        
        let slope = calculateLinearRegressionSlope(yValues: hitRates)
        return max(0, min(1, slope + 0.5))
    }

    private static func createEmptyPerformanceStats() -> AthletePerformanceStats {
        let emptyCategory = CategoryPerformanceStats(attempts: 0, hits: 0, deductions: 0, skillsInCategory: 0)
        return AthletePerformanceStats(
            totalAttempts: 0,
            totalHits: 0,
            totalDeductions: 0,
            majorFaults: 0,
            minorFaults: 0,
            runThruCount: 0,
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
}
