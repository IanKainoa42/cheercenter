//
//  CompetitiveCalculator.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/5/25.
//

import CoreData
import Foundation
// Optimization: Using .lazy.filter avoids intermediate array allocations during O(N) counts.


// Import required models and utilities
// Note: These imports will be resolved when the files are properly organized

/// Calculator for competitive metrics and team rankings
struct CompetitiveCalculator {
    /// Calculate comprehensive competitive metrics for an athlete
    /// - Parameters:
    ///   - athlete: The athlete to analyze
    ///   - team: The team the athlete belongs to
    /// - Returns: Detailed competitive metrics including rankings and ratings
    static func calculate(for athlete: Athlete, team: Team) -> AthleteCompetitiveMetrics {
        guard let performances = athlete.performances as? Set<SkillPerformance> else {
            return createEmptyCompetitiveMetrics()
        }

        let seasonAttempts = performances.count
        var seasonHits = 0
        var seasonDeductions = 0.0

        // ⚡ Bolt: Use Schwartzian transform to map Core Data relationships once (O(N))
        // instead of repeatedly accessing them during the O(N log N) sort comparisons.
        let fallback = Date.distantPast
        let sortedPerformances = performances
            .map { ($0, $0.session?.date ?? fallback) }
            .sorted { $0.1 < $1.1 }
            .map { $0.0 }

        let lastDate = sortedPerformances.last?.session?.date

        // ⚡ Bolt: Combine season-level metrics, session-level parsing, and hit streaks in a single O(N) pass
        var bestSessionHitRate = 0.0
        var mostAttemptsInSession = 0
        var currentSessionDate: Date? = nil
        var sessionAttempts = 0
        var currentSessionHits = 0
        var currentStreak = 0
        var longestHitStreak = 0

        for performance in sortedPerformances {
            let isHit = performance.statusValue.isHit
            if isHit {
                seasonHits += 1
                currentStreak += 1
                if currentStreak > longestHitStreak { longestHitStreak = currentStreak }
            } else {
                currentStreak = 0
            }
            let deduction = performance.deductionValue
            if deduction > 0 { seasonDeductions += deduction }

            let date = performance.session?.date ?? Date()
            if currentSessionDate != date {
                if sessionAttempts > 0 {
                    let hitRate = Double(currentSessionHits) / Double(sessionAttempts)
                    if hitRate > bestSessionHitRate { bestSessionHitRate = hitRate }
                    if sessionAttempts > mostAttemptsInSession { mostAttemptsInSession = sessionAttempts }
                }
                currentSessionDate = date
                sessionAttempts = 0
                currentSessionHits = 0
            }

            sessionAttempts += 1
            if isHit {
                currentSessionHits += 1
            }
        }

        if sessionAttempts > 0 {
            let hitRate = Double(currentSessionHits) / Double(sessionAttempts)
            if hitRate > bestSessionHitRate { bestSessionHitRate = hitRate }
            if sessionAttempts > mostAttemptsInSession { mostAttemptsInSession = sessionAttempts }
        }

        let teamRankHitRate = calculateTeamRanking(for: athlete, team: team, metric: RankingMetric.hitRate)
        let teamRankConsistency = calculateTeamRanking(for: athlete, team: team, metric: RankingMetric.consistency)
        let teamRankWorkload = calculateTeamRanking(for: athlete, team: team, metric: RankingMetric.workload)

        let valorRating = calculateValorRating(performances: performances, attempts: seasonAttempts, hits: seasonHits)
        let clutchRating = PerformanceCalculator.calculateClutchFactor(from: sortedPerformances) * 100
        let versatilityScore = calculateVersatilityScore(for: athlete)
        let leadershipScore = calculateLeadershipScore(for: athlete, team: team)

        return AthleteCompetitiveMetrics(
            seasonAttempts: seasonAttempts,
            seasonHits: seasonHits,
            seasonDeductions: seasonDeductions,
            seasonsPlayed: calculateSeasonsPlayed(for: athlete),
            bestHitRateInSession: bestSessionHitRate,
            mostAttemptsInSession: mostAttemptsInSession,
            longestHitStreak: longestHitStreak,
            bestPerformanceDate: lastDate,
            teamRankHitRate: teamRankHitRate,
            teamRankConsistency: teamRankConsistency,
            teamRankWorkload: teamRankWorkload,
            valorRating: valorRating,
            clutchRating: clutchRating,
            versatilityScore: versatilityScore,
            leadershipScore: leadershipScore
        )
    }

    /// Calculate metrics for a batch of athletes efficiently, avoiding O(N^2) ranking re-evaluations
    /// - Parameters:
    ///   - athletes: The collection of athletes to analyze
    ///   - team: The team containing the athletes
    /// - Returns: A dictionary mapping athlete object IDs to their metrics
    static func calculateBatch<C: Collection>(for athletes: C, team: Team) -> [NSManagedObjectID: AthleteCompetitiveMetrics] where C.Element == Athlete {
        var results: [NSManagedObjectID: AthleteCompetitiveMetrics] = [:]
        guard let allTeamAthletes = team.athletes as? Set<Athlete>, allTeamAthletes.count > 1 else {
            for athlete in athletes { results[athlete.objectID] = calculate(for: athlete, team: team) }
            return results
        }

        // 1. Pre-calculate base metrics for all team athletes to avoid O(N^2) evaluation
        var baseMetrics: [NSManagedObjectID: (hitRate: Double, consistency: Double, workload: Double)] = [:]
        for athlete in allTeamAthletes {
            let hitRate = getMetricValue(for: athlete, metric: .hitRate)
            let consistency = getMetricValue(for: athlete, metric: .consistency)
            let workload = getMetricValue(for: athlete, metric: .workload)
            baseMetrics[athlete.objectID] = (hitRate, consistency, workload)
        }

        // 2. Process the requested athletes using the pre-calculated metrics for rankings
        for athlete in athletes {
            guard let performances = athlete.performances as? Set<SkillPerformance> else {
                results[athlete.objectID] = createEmptyCompetitiveMetrics()
                continue
            }

            let seasonAttempts = performances.count
            var seasonHits = 0
            var seasonDeductions = 0.0

            // ⚡ Bolt: Use Schwartzian transform to map Core Data relationships once
            let fallback = Date.distantPast
            let sortedPerformances = performances
                .map { ($0, $0.session?.date ?? fallback) }
                .sorted { $0.1 < $1.1 }
                .map { $0.0 }

            let lastDate = sortedPerformances.last?.session?.date

            var bestSessionHitRate = 0.0
            var mostAttemptsInSession = 0
            var currentSessionDate: Date? = nil
            var sessionAttempts = 0
            var currentSessionHits = 0
            var currentStreak = 0
            var longestHitStreak = 0

            for performance in sortedPerformances {
                let isHit = performance.statusValue.isHit
                if isHit {
                    seasonHits += 1
                    currentStreak += 1
                    if currentStreak > longestHitStreak { longestHitStreak = currentStreak }
                } else {
                    currentStreak = 0
                }
                let deduction = performance.deductionValue
                if deduction > 0 { seasonDeductions += deduction }

                let date = performance.session?.date ?? Date()
                if currentSessionDate != date {
                    if sessionAttempts > 0 {
                        let hitRate = Double(currentSessionHits) / Double(sessionAttempts)
                        if hitRate > bestSessionHitRate { bestSessionHitRate = hitRate }
                        if sessionAttempts > mostAttemptsInSession { mostAttemptsInSession = sessionAttempts }
                    }
                    currentSessionDate = date
                    sessionAttempts = 0
                    currentSessionHits = 0
                }
                sessionAttempts += 1
                if isHit { currentSessionHits += 1 }
            }

            if sessionAttempts > 0 {
                let hitRate = Double(currentSessionHits) / Double(sessionAttempts)
                if hitRate > bestSessionHitRate { bestSessionHitRate = hitRate }
                if sessionAttempts > mostAttemptsInSession { mostAttemptsInSession = sessionAttempts }
            }

            let targetBase = baseMetrics[athlete.objectID] ?? (0.0, 0.0, 0.0)
            var rankHitRate = 1
            var rankConsistency = 1
            var rankWorkload = 1

            for (otherId, otherMetrics) in baseMetrics {
                if otherId != athlete.objectID {
                    if otherMetrics.hitRate > targetBase.hitRate { rankHitRate += 1 }
                    if otherMetrics.consistency > targetBase.consistency { rankConsistency += 1 }
                    if otherMetrics.workload > targetBase.workload { rankWorkload += 1 }
                }
            }

            results[athlete.objectID] = AthleteCompetitiveMetrics(
                seasonAttempts: seasonAttempts,
                seasonHits: seasonHits,
                seasonDeductions: seasonDeductions,
                seasonsPlayed: calculateSeasonsPlayed(for: athlete),
                bestHitRateInSession: bestSessionHitRate,
                mostAttemptsInSession: mostAttemptsInSession,
                longestHitStreak: longestHitStreak,
                bestPerformanceDate: lastDate,
                teamRankHitRate: rankHitRate,
                teamRankConsistency: rankConsistency,
                teamRankWorkload: rankWorkload,
                valorRating: calculateValorRating(performances: performances, attempts: seasonAttempts, hits: seasonHits),
                clutchRating: PerformanceCalculator.calculateClutchFactor(from: sortedPerformances) * 100,
                versatilityScore: calculateVersatilityScore(for: athlete),
                leadershipScore: calculateLeadershipScore(for: athlete, team: team)
            )
        }
        return results
    }

    /// Create empty competitive metrics for athletes with no performance data
    /// - Returns: Empty competitive metrics with default values
    static func createEmptyCompetitiveMetrics() -> AthleteCompetitiveMetrics {
        AthleteCompetitiveMetrics(
            seasonAttempts: 0,
            seasonHits: 0,
            seasonDeductions: 0,
            seasonsPlayed: 0,
            bestHitRateInSession: 0,
            mostAttemptsInSession: 0,
            longestHitStreak: 0,
            bestPerformanceDate: nil,
            teamRankHitRate: 1,
            teamRankConsistency: 1,
            teamRankWorkload: 1,
            valorRating: 0,
            clutchRating: 0,
            versatilityScore: 0,
            leadershipScore: 0
        )
    }

    /// Calculate team ranking for a specific metric
    /// - Parameters:
    ///   - athlete: The athlete to rank
    ///   - team: The team containing all athletes
    ///   - metric: The metric to rank by
    /// - Returns: Team ranking (1 = best)
    private static func calculateTeamRanking(for athlete: Athlete, team: Team, metric: RankingMetric) -> Int {
        guard let allAthletes = team.athletes as? Set<Athlete>, allAthletes.count > 1 else { return 1 }

        // ⚡ Bolt: Replace O(N log N) sorting evaluation with a single O(N) pass to find rank.
        let targetValue = getMetricValue(for: athlete, metric: metric)
        var rank = 1

        for otherAthlete in allAthletes {
            if otherAthlete.objectID != athlete.objectID {
                let otherValue = getMetricValue(for: otherAthlete, metric: metric)
                if otherValue > targetValue {
                    rank += 1
                }
            }
        }

        return rank
    }

    /// Get the metric value for ranking purposes
    /// - Parameters:
    ///   - athlete: The athlete to evaluate
    ///   - metric: The metric to calculate
    /// - Returns: The metric value as a Double
    private static func getMetricValue(for athlete: Athlete, metric: RankingMetric) -> Double {
        switch metric {
        case .hitRate:
            guard let performances = athlete.performances as? Set<SkillPerformance>, !performances.isEmpty else { return 0 }
            // ⚡ Bolt: Replace lazy filter counts with single loops over Set avoiding abstraction overhead
            var hits = 0
            for perf in performances where perf.statusValue.isHit { hits += 1 }
            return Double(hits) / Double(performances.count)
        case .consistency:
            guard let performances = athlete.performances as? Set<SkillPerformance> else { return 0 }
            return PerformanceCalculator.calculateConsistency(from: performances)
        case .workload:
            guard let skills = athlete.skills as? Set<Skill> else { return 0 }
            return Double(skills.count)
        }
    }

    /// Calculate seasons played based on performance history
    /// - Parameter athlete: The athlete to analyze
    /// - Returns: Number of seasons played
    private static func calculateSeasonsPlayed(for athlete: Athlete) -> Int {
        guard let performances = athlete.performances as? Set<SkillPerformance> else { return 1 }
        let sessionDates = Set(performances.compactMap { $0.session?.date })
        let sortedDates = sessionDates.sorted()
        guard let first = sortedDates.first, let last = sortedDates.last else { return 1 }
        let timeSpan = last.timeIntervalSince(first)
        let monthsSpan = timeSpan / (30 * 24 * 60 * 60)
        return max(1, Int(monthsSpan / 6) + 1)
    }

    /// Calculate valor rating based on performance and attempt volume
    /// - Parameters:
    ///   - performances: Set of all performances
    ///   - attempts: Total number of attempts
    ///   - hits: Total number of hits
    /// - Returns: Valor rating score
    private static func calculateValorRating(performances: Set<SkillPerformance>, attempts: Int, hits: Int) -> Double {
        guard attempts > 0 else { return 0 }
        let hitRate = Double(hits) / Double(attempts)
        let attemptMultiplier = min(Double(attempts) / 100.0, 2.0)
        return (hitRate * 100) * attemptMultiplier
    }

    /// Calculate versatility score based on skill diversity
    /// - Parameter athlete: The athlete to analyze
    /// - Returns: Versatility score (0-100)
    private static func calculateVersatilityScore(for athlete: Athlete) -> Double {
        guard let skills = athlete.skills as? Set<Skill> else { return 0 }
        let types = skills.compactMap { $0.name?.lowercased() }
        var buckets: Set<String> = []
        for name in types {
            if OfficialSkillsData.shared.isStuntSkillName(name) { buckets.insert("stunt") } else if OfficialSkillsData.shared.isTumblingSkillName(name) { buckets.insert("tumbling") } else if OfficialSkillsData.shared.isJumpSkillName(name) { buckets.insert("jump") } else if OfficialSkillsData.shared.isTossSkillName(name) { buckets.insert("toss") } else { buckets.insert("other") }
        }
        return Double(buckets.count) * 20
    }

    /// Calculate leadership score based on consistency, tenure, and stunt positions
    /// - Parameters:
    ///   - athlete: The athlete to analyze
    ///   - team: The team the athlete belongs to
    /// - Returns: Leadership score (0-100)
    private static func calculateLeadershipScore(for athlete: Athlete, team: Team) -> Double {
        var score = 0.0
        if let performances = athlete.performances as? Set<SkillPerformance>, !performances.isEmpty {
            let consistency = PerformanceCalculator.calculateConsistency(from: performances)
            score += consistency * 40
        }
        if let performances = athlete.performances as? Set<SkillPerformance> {
            let performanceCount = performances.count
            let tenureScore = min(Double(performanceCount) / 100.0, 1.0) * 30
            score += tenureScore
        }
        if let stuntGroups = CoreDataSafetyUtils.safeGetObjects(athlete.stuntGroupsAsFlyer, as: StuntGroup.self) {
            score += min(Double(stuntGroups.count) * 10, 30)
        }
        if let stuntGroups = CoreDataSafetyUtils.safeGetObjects(athlete.stuntGroupsAsMainBase, as: StuntGroup.self) {
            score += min(Double(stuntGroups.count) * 8, 20)
        }
        return min(score, 100.0)
    }
}
