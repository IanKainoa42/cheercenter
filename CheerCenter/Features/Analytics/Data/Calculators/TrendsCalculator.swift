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
            let hits = sessionPerformances.lazy.filter { $0.statusValue.isHit }.count
            let attempts = sessionPerformances.count
            let deductions = sessionPerformances.reduce(0.0) { $0 + max($1.deductionValue, 0) }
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
        let sumX = dataPoints.enumerated().reduce(0.0) { $0 + Double($1.offset) }
        let sumY = dataPoints.reduce(0.0) { $0 + $1.hitRate }
        let sumXY = dataPoints.enumerated().reduce(0.0) { $0 + Double($1.offset) * $1.element.hitRate }
        let sumX2 = dataPoints.enumerated().reduce(0.0) { $0 + Double($1.offset * $1.offset) }
        let slope = (sampleCount * sumXY - sumX * sumY) / (sampleCount * sumX2 - sumX * sumX)
        return min(max(slope, -1.0), 1.0)
    }

    /// Calculates consistency trend based on variance in hit rates
    /// - Parameter dataPoints: Array of performance data points over time
    /// - Returns: Consistency trend value between 0 and 1
    private static func calculateConsistencyTrend(from dataPoints: [PerformanceDataPoint]) -> Double {
        guard dataPoints.count >= 3 else { return 0.5 }
        let hitRates = dataPoints.map { $0.hitRate }
        let mean = hitRates.reduce(0, +) / Double(hitRates.count)
        let variance = hitRates.reduce(0) { $0 + pow($1 - mean, 2) } / Double(hitRates.count)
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
                    let performancesToDate = Array(sortedPerformances[0...index])
                    let hits = performancesToDate.lazy.filter { $0.statusValue.isHit }.count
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
