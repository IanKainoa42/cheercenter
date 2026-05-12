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
        // ⚡ Bolt: Replace O(N) Dictionary grouping and intermediate array allocations with a localized map.
        // We use an O(N) pass to group aggregate statistics, avoiding intermediate sub-arrays entirely,
        // and only sorting the much smaller resulting groups.
        var sessionAggregates: [Date: (hits: Int, deductions: Double, attempts: Int)] = [:]

        let fallbackDate = Date()
        for performance in performances {
            let date = performance.session?.date ?? fallbackDate
            let isHit = performance.statusValue.isHit
            let deduction = max(performance.deductionValue, 0)

            if let existing = sessionAggregates[date] {
                sessionAggregates[date] = (
                    hits: existing.hits + (isHit ? 1 : 0),
                    deductions: existing.deductions + deduction,
                    attempts: existing.attempts + 1
                )
            } else {
                sessionAggregates[date] = (
                    hits: isHit ? 1 : 0,
                    deductions: deduction,
                    attempts: 1
                )
            }
        }

        let performanceOverTime: [PerformanceDataPoint] = sessionAggregates.map { date, aggregate in
            let hitRate = aggregate.attempts > 0 ? Double(aggregate.hits) / Double(aggregate.attempts) : 0
            return PerformanceDataPoint(
                date: date,
                hitRate: hitRate,
                deductions: aggregate.deductions,
                attempts: aggregate.attempts
            )
        }.sorted { $0.date < $1.date }

        let hitRates = performanceOverTime.map { $0.hitRate }

        let improvementTrend = calculateImprovementTrend(from: hitRates)
        let consistencyTrend = calculateConsistencyTrend(from: hitRates)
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

    /// Calculates improvement trend using linear regression on hit rates
    /// - Parameter hitRates: Array of hit rates over time
    /// - Returns: Improvement trend value between -1 and 1
    private static func calculateImprovementTrend(from hitRates: [Double]) -> Double {
        guard hitRates.count >= 2 else { return 0 }
        let slope = PerformanceCalculator.calculateLinearRegressionSlope(yValues: hitRates)
        return min(max(slope, -1.0), 1.0)
    }

    /// Calculates consistency trend based on variance in hit rates
    /// - Parameter hitRates: Array of hit rates over time
    /// - Returns: Consistency trend value between 0 and 1
    private static func calculateConsistencyTrend(from hitRates: [Double]) -> Double {
        guard hitRates.count >= 3 else { return 0.5 }
        return PerformanceCalculator.calculateConsistencyScore(yValues: hitRates)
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
        // ⚡ Bolt: Single pass aggregation instead of Dictionary(grouping:) + array allocation
        var skillGroups: [String: [SkillPerformance]] = [:]
        for performance in performances {
            skillGroups[performance.displaySkillName, default: []].append(performance)
        }

        let fallbackDate = Date()
        return skillGroups.flatMap { skillName, skillPerformances in
            let sortedPerformances = skillPerformances
                .map { ($0, $0.session?.date ?? fallbackDate) }
                .sorted { $0.1 < $1.1 }
                .map { $0.0 }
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
                        date: performance.session?.date ?? fallbackDate,
                        skillName: skillName,
                        hitRate: hitRate,
                        difficulty: performance.skill?.difficulty ?? "Unknown"
                    )
                }
        }
    }
}
