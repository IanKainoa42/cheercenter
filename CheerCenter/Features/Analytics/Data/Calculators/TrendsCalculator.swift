//
//  TrendsCalculator.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/5/25.
//

import CoreData
import Foundation
// Optimization: Using .lazy.filter avoids intermediate array allocations during O(N) counts.


// Import required models and utilities
// Note: These imports will be resolved when the files are properly organized

/// Calculator for performance trends and historical analysis
struct TrendsCalculator {
    /// Calculate comprehensive trend analysis for an athlete
    /// - Parameter athlete: The athlete to analyze
    /// - Returns: Detailed trends data including performance over time and improvement patterns
    static func calculate(for athlete: Athlete) -> AthleteTrendsData {
        guard let performances = athlete.performances as? Set<SkillPerformance> else {
            return AthleteTrendsData(
                performanceOverTime: [],
                skillProgressionHistory: [],
                improvementTrend: 0,
                consistencyTrend: 0,
                recentForm: .average
            )
        }
        let groupedBySession = Dictionary(grouping: performances) { $0.session?.date ?? Date() }
        let performanceOverTime: [PerformanceDataPoint] = groupedBySession.compactMap { date, sessionPerformances in
            // ⚡ Bolt: Consolidate multiple O(N) traversals (.filter.count, .reduce) into a single pass
            var hits = 0
            var deductions = 0.0
            let attempts = sessionPerformances.count

            for perf in sessionPerformances {
                if perf.statusValue.isHit {
                    hits += 1
                }
                deductions += max(perf.deductionValue, 0)
            }

            let hitRate = attempts > 0 ? Double(hits) / Double(attempts) : 0
            return PerformanceDataPoint(date: date, hitRate: hitRate, deductions: deductions, attempts: attempts)
        }.sorted { $0.date < $1.date }

        let improvementTrend = calculateImprovementTrend(from: performanceOverTime)
        let consistencyTrend = calculateConsistencyTrend(from: performanceOverTime)
        let recentForm = determineRecentForm(from: performanceOverTime)
        let skillProgressionHistory = calculateSkillProgression(from: performances)
        return AthleteTrendsData(
            performanceOverTime: performanceOverTime,
            skillProgressionHistory: skillProgressionHistory,
            improvementTrend: improvementTrend,
            consistencyTrend: consistencyTrend,
            recentForm: recentForm
        )
    }

    /// Calculates improvement trend using linear regression on performance data points
    /// - Parameter dataPoints: Array of performance data points over time
    /// - Returns: Improvement trend value between -1 and 1
    private static func calculateImprovementTrend(from dataPoints: [PerformanceDataPoint]) -> Double {
        guard dataPoints.count >= 2 else { return 0 }
        let sampleCount = Double(dataPoints.count)
        // ⚡ Bolt: Consolidate 4 independent O(N) enumerations/reductions into a single O(N) pass
        var sumX = 0.0
        var sumY = 0.0
        var sumXY = 0.0
        var sumX2 = 0.0

        for (index, point) in dataPoints.enumerated() {
            let x = Double(index)
            let y = point.hitRate
            sumX += x
            sumY += y
            sumXY += x * y
            sumX2 += x * x
        }

        let slope = (sampleCount * sumXY - sumX * sumY) / (sampleCount * sumX2 - sumX * sumX)
        return min(max(slope, -1.0), 1.0)
    }

    /// Calculates consistency trend based on variance in hit rates
    /// - Parameter dataPoints: Array of performance data points over time
    /// - Returns: Consistency trend value between 0 and 1
    private static func calculateConsistencyTrend(from dataPoints: [PerformanceDataPoint]) -> Double {
        guard dataPoints.count >= 3 else { return 0.5 }
        // ⚡ Bolt: Use .lazy.map to avoid intermediate array allocation
        let hitRates = dataPoints.lazy.map { $0.hitRate }
        let mean = hitRates.reduce(0, +) / Double(dataPoints.count)
        // ⚡ Bolt: Replace pow(x, 2) with explicit (diff * diff) for substantial performance gain
        let variance = hitRates.reduce(0) { sum, rate in
            let diff = rate - mean
            return sum + (diff * diff)
        } / Double(dataPoints.count)
        return max(0, 1.0 - sqrt(variance))
    }

    /// Determine recent form status based on latest performance
    /// - Parameter dataPoints: Array of performance data points over time
    /// - Returns: Recent form status enum
    private static func determineRecentForm(from dataPoints: [PerformanceDataPoint]) -> RecentFormStatus {
        guard let recentData = dataPoints.suffix(3).last else { return .average }
        let recentHitRate = recentData.hitRate
        switch recentHitRate {
        case 0.9...:
            return .excellent
        case 0.75..<0.9:
            return .good
        case 0.6..<0.75:
            return .average
        case 0.4..<0.6:
            return .concerningDecline
        default:
            return .needsImprovement
        }
    }

    /// Calculate skill progression history for individual skills
    /// - Parameter performances: Set of all performances to analyze
    /// - Returns: Array of skill progression points showing improvement over time
    private static func calculateSkillProgression(from performances: Set<SkillPerformance>) -> [SkillProgressionPoint] {
        let skillGroups = Dictionary(grouping: performances) { $0.displaySkillName }
        return skillGroups.flatMap { skillName, skillPerformances in
            let sortedPerformances = skillPerformances.sorted { ($0.session?.date ?? Date()) < ($1.session?.date ?? Date()) }
            return stride(from: 0, to: sortedPerformances.count, by: max(1, sortedPerformances.count / 5))
                .compactMap { (index: Int) -> SkillProgressionPoint? in
                    guard index < sortedPerformances.count else { return nil }
                    let performance = sortedPerformances[index]
                    // ⚡ Bolt: Use prefix to avoid intermediate Array allocation
                    let performancesToDate = sortedPerformances.prefix(index + 1)
                    // ⚡ Bolt: Replace lazy filter counts with single loops over Sequence avoiding abstraction overhead
                    var hits = 0
                    for perf in performancesToDate where perf.statusValue.isHit { hits += 1 }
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
}
