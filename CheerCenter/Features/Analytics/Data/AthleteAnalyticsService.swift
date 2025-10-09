//
//  AthleteAnalyticsService.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/5/25.
//
// swiftlint:disable file_length

import CoreData
import Foundation
import SwiftUI
// swiftlint:disable type_body_length

// MARK: - Analytics Service

/// Comprehensive analytics service for athlete performance tracking and analysis.
/// Provides detailed performance profiles, workload analysis, skill breakdowns,
/// trend analysis, and competitive metrics for individual athletes.
@MainActor
class AthleteAnalyticsService: ObservableObject {
    @Published var isCalculating = false
    @Published var lastCalculated: Date?
    
    private let context: NSManagedObjectContext
    
    nonisolated init(context: NSManagedObjectContext = PersistenceController.shared.container.viewContext) {
        self.context = context
    }

    // MARK: - Component Calculators (contained sub-services)
    // These lightweight calculators keep the main service small and focused.
    // They are nested to remain encapsulated within the main service.
    private struct WorkloadCalculator {
        static func calculate(for athlete: Athlete) -> AthleteWorkload {
            guard let skills = athlete.skills as? Set<Skill> else {
                return AthleteWorkload(
                    totalSkills: 0,
                    stuntSkills: 0,
                    tumblingPasses: 0,
                    jumpSkills: 0,
                    pyramidPositions: 0,
                    tossSkills: 0,
                    assignedStunts: [],
                    assignedPasses: [],
                    assignedJumps: [],
                    assignedPositions: []
                )
            }

            var stuntCount = 0
            var tumblingCount = 0
            var jumpCount = 0
            var pyramidCount = 0
            var tossCount = 0

            var stunts: [StuntAssignment] = []
            var passes: [PassAssignment] = []
            var jumps: [JumpAssignment] = []
            var positions: [PositionAssignment] = []

            for skill in skills {
                guard CoreDataSafetyUtils.isValidObject(skill) else { continue }

                let skillName = skill.name ?? "Unknown"
                let difficulty = skill.difficulty ?? "Unknown"
                let sectionName = skill.sectionName ?? "Unknown"

                if AthleteAnalyticsService.isStuntSkill(skillName) {
                    if let stuntGroups = CoreDataSafetyUtils.safeGetObjects(skill.stuntGroups, as: StuntGroup.self) {
                        stuntCount += stuntGroups.count
                        for stuntGroup in stuntGroups {
                            let role = determineStuntRole(for: athlete, in: stuntGroup)
                            stunts.append(StuntAssignment(
                                stuntName: skillName,
                                role: role,
                                difficulty: difficulty,
                                section: sectionName
                            ))
                        }
                    }
                } else if AthleteAnalyticsService.isTumblingSkill(skillName) {
                    tumblingCount += 1
                    let passType: PassType = AthleteAnalyticsService.isRunningTumbling(skillName) ? .runningTumbling : .standingTumbling
                    passes.append(PassAssignment(
                        passName: skillName,
                        passType: passType,
                        difficulty: difficulty,
                        section: sectionName
                    ))
                } else if AthleteAnalyticsService.isJumpSkill(skillName) {
                    jumpCount += 1
                    jumps.append(JumpAssignment(
                        jumpName: skillName,
                        jumpType: JumpType.determineJumpType(from: skillName),
                        difficulty: difficulty,
                        section: sectionName
                    ))
                } else if AthleteAnalyticsService.isPyramidSkill(sectionName) {
                    pyramidCount += 1
                    positions.append(PositionAssignment(
                        positionName: skillName,
                        section: sectionName,
                        importance: PositionImportance.determineImportance(for: .spotter, in: sectionName)
                    ))
                } else if AthleteAnalyticsService.isTossSkill(skillName) {
                    if let stuntGroups = CoreDataSafetyUtils.safeGetObjects(skill.stuntGroups, as: StuntGroup.self) {
                        tossCount += stuntGroups.count
                    }
                }
            }

            if CoreDataSafetyUtils.isValidObject(athlete) {
                if let stuntGroups = CoreDataSafetyUtils.safeGetObjects(athlete.stuntGroupsAsFlyer, as: StuntGroup.self) {
                    for group in stuntGroups {
                        positions.append(PositionAssignment(
                            positionName: "Flyer - \(group.name ?? "Unknown")",
                            section: "Stunts",
                            importance: PositionImportance.determineImportance(for: .flyer, in: "Stunts")
                        ))
                    }
                }
            }

            return AthleteWorkload(
                totalSkills: skills.count,
                stuntSkills: stuntCount,
                tumblingPasses: tumblingCount,
                jumpSkills: jumpCount,
                pyramidPositions: pyramidCount,
                tossSkills: tossCount,
                assignedStunts: stunts,
                assignedPasses: passes,
                assignedJumps: jumps,
                assignedPositions: positions
            )
        }

        private static func determineStuntRole(for athlete: Athlete, in stuntGroup: StuntGroup) -> StuntRole {
            if CoreDataSafetyUtils.safeObjectComparison(stuntGroup.flyer, athlete) { return .flyer }
            if CoreDataSafetyUtils.safeObjectComparison(stuntGroup.mainBase, athlete) { return .mainBase }
            if CoreDataSafetyUtils.safeObjectComparison(stuntGroup.sideBase, athlete) { return .sideBase }
            if CoreDataSafetyUtils.safeObjectComparison(stuntGroup.frontSpot, athlete) { return .frontSpot }
            if CoreDataSafetyUtils.safeObjectComparison(stuntGroup.spotter, athlete) { return .spotter }
            return .spotter
        }
    }

    struct PerformanceCalculator {
        private struct SkillCounts { let stunt: Int; let tumbling: Int; let jump: Int; let pyramid: Int }
        private struct CategorizedPerformances {
            let stunt: Set<SkillPerformance>
            let tumbling: Set<SkillPerformance>
            let jump: Set<SkillPerformance>
            let pyramid: Set<SkillPerformance>
        }
        static func calculate(for athlete: Athlete) -> AthletePerformanceStats {
            guard let performances = athlete.performances as? Set<SkillPerformance> else {
                return createEmptyPerformanceStats()
            }

            let totalAttempts = performances.count
            let hits = performances.filter { $0.statusValue.isHit }.count
            let totalDeductions = performances.reduce(0.0) { $0 + max($1.deductionValue, 0) }
            let majorFaults = performances.filter { $0.statusValue.isMajorFault }.count
            let minorFaults = totalAttempts - hits - majorFaults

            let skillCounts: SkillCounts = calculateSkillCounts(for: athlete)
            let categorizedPerformances: CategorizedPerformances = categorizePerformances(performances)

            let stuntStats = calculateCategoryStats(categorizedPerformances.stunt, skillCount: skillCounts.stunt)
            let tumblingStats = calculateCategoryStats(categorizedPerformances.tumbling, skillCount: skillCounts.tumbling)
            let jumpStats = calculateCategoryStats(categorizedPerformances.jump, skillCount: skillCounts.jump)
            let pyramidStats = calculateCategoryStats(categorizedPerformances.pyramid, skillCount: skillCounts.pyramid)

            let hitRate = totalAttempts > 0 ? Double(hits) / Double(totalAttempts) : 0
            let avgDeduction = totalAttempts > 0 ? totalDeductions / Double(totalAttempts) : 0

            let consistency = calculateConsistency(from: performances)
            let clutchFactor = calculateClutchFactor(from: performances)
            let improvementRate = calculateImprovementRate(from: performances)

            return AthletePerformanceStats(
                totalAttempts: totalAttempts,
                totalHits: hits,
                totalDeductions: totalDeductions,
                majorFaults: majorFaults,
                minorFaults: minorFaults,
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

        private static func calculateSkillCounts(for athlete: Athlete) -> SkillCounts {
            guard let skills = athlete.skills as? Set<Skill> else { return SkillCounts(stunt: 0, tumbling: 0, jump: 0, pyramid: 0) }
            var stuntCount = 0, tumblingCount = 0, jumpCount = 0, pyramidCount = 0

            for skill in skills {
                guard CoreDataSafetyUtils.isValidObject(skill) else { continue }
                let skillName = skill.name ?? ""
                let sectionName = skill.sectionName ?? ""

                if AthleteAnalyticsService.isStuntSkill(skillName) {
                    if let stuntGroups = CoreDataSafetyUtils.safeGetObjects(skill.stuntGroups, as: StuntGroup.self) {
                        stuntCount += stuntGroups.count
                    }
                } else if AthleteAnalyticsService.isTumblingSkill(skillName) {
                    tumblingCount += 1
                } else if AthleteAnalyticsService.isJumpSkill(skillName) {
                    jumpCount += 1
                } else if AthleteAnalyticsService.isPyramidSkill(sectionName) {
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

                if AthleteAnalyticsService.isStuntSkill(skillName) {
                    stunt.insert(performance)
                } else if AthleteAnalyticsService.isTumblingSkill(skillName) {
                    tumbling.insert(performance)
                } else if AthleteAnalyticsService.isJumpSkill(skillName) {
                    jump.insert(performance)
                } else if AthleteAnalyticsService.isPyramidSkill(sectionName) {
                    pyramid.insert(performance)
                }
            }

            return CategorizedPerformances(stunt: stunt, tumbling: tumbling, jump: jump, pyramid: pyramid)
        }

        private static func calculateCategoryStats(_ performances: Set<SkillPerformance>, skillCount: Int) -> CategoryPerformanceStats {
            let attempts = performances.count
            let hits = performances.filter { $0.statusValue.isHit }.count
            let deductions = performances.reduce(0.0) { $0 + max($1.deductionValue, 0) }
            return CategoryPerformanceStats(attempts: attempts, hits: hits, deductions: deductions, skillsInCategory: skillCount)
        }

        static func calculateConsistency(from performances: Set<SkillPerformance>) -> Double {
            let sessionGroups = Dictionary(grouping: performances) { $0.session?.date ?? Date.distantPast }
            guard sessionGroups.count > 1 else { return 1.0 }

            let sessionHitRates = sessionGroups.values.compactMap { sessionPerfs -> Double? in
                guard !sessionPerfs.isEmpty else { return nil }
                let hits = sessionPerfs.reduce(0) { count, perf in count + (perf.statusValue.isHit ? 1 : 0) }
                return Double(hits) / Double(sessionPerfs.count)
            }
            guard sessionHitRates.count > 1 else { return 1.0 }

            let mean = sessionHitRates.reduce(0, +) / Double(sessionHitRates.count)
            let variance = sessionHitRates.reduce(0) { $0 + pow($1 - mean, 2) } / Double(sessionHitRates.count)
            let standardDeviation = sqrt(variance)
            return max(0, 1.0 - standardDeviation)
        }

        static func calculateClutchFactor(from performances: Set<SkillPerformance>) -> Double {
            let sortedPerformances = performances.sorted { ($0.session?.date ?? Date.distantPast) < ($1.session?.date ?? Date.distantPast) }
            guard sortedPerformances.count >= 4 else { return 0.5 }
            let splitPoint = max(1, sortedPerformances.count / 4)
            let earlyPerformances = Array(sortedPerformances.prefix(splitPoint))
            let latePerformances = Array(sortedPerformances.suffix(splitPoint))
            let earlyHitRate = earlyPerformances.isEmpty ? 0 : Double(earlyPerformances.filter { $0.statusValue.isHit }.count) / Double(earlyPerformances.count)
            let lateHitRate = latePerformances.isEmpty ? 0 : Double(latePerformances.filter { $0.statusValue.isHit }.count) / Double(latePerformances.count)
            return max(0, min(1, lateHitRate - earlyHitRate + 0.5))
        }

        private static func calculateImprovementRate(from performances: Set<SkillPerformance>) -> Double {
            let sortedPerformances = performances.sorted { ($0.session?.date ?? Date.distantPast) < ($1.session?.date ?? Date.distantPast) }
            guard sortedPerformances.count >= 3 else { return 0.0 }
            let sessionGroups = Dictionary(grouping: sortedPerformances) { $0.session?.date ?? Date.distantPast }
            let sessionData = sessionGroups.compactMap { date, perfs -> (x: Double, y: Double)? in
                guard !perfs.isEmpty else { return nil }
                let hitRate = Double(perfs.filter { $0.statusValue.isHit }.count) / Double(perfs.count)
                guard let sessionIndex = sortedPerformances.firstIndex(where: { $0.session?.date == date }) else { return nil }
                return (x: Double(sessionIndex), y: hitRate)
            }.sorted { $0.x < $1.x }
            guard sessionData.count >= 2 else { return 0.0 }
            let sampleCount = Double(sessionData.count)
            let sumX = sessionData.reduce(0) { $0 + $1.x }
            let sumY = sessionData.reduce(0) { $0 + $1.y }
            let sumXY = sessionData.reduce(0) { $0 + $1.x * $1.y }
            let sumX2 = sessionData.reduce(0) { $0 + $1.x * $1.x }
            let slope = (sampleCount * sumXY - sumX * sumY) / (sampleCount * sumX2 - sumX * sumX)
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

    private struct SkillBreakdownCalculator {
        static func calculate(for athlete: Athlete) -> AthleteSkillBreakdown {
            guard let performances = athlete.performances as? Set<SkillPerformance> else {
                return AthleteSkillBreakdown(stuntBreakdown: [], tumblingBreakdown: [], jumpBreakdown: [], pyramidBreakdown: [])
            }
            let groupedPerformances = Dictionary(grouping: performances) { $0.displaySkillName }
            let stuntBreakdown = createSkillDetails(from: groupedPerformances, filter: { AthleteAnalyticsService.isStuntSkill($0) })
            let tumblingBreakdown = createSkillDetails(from: groupedPerformances, filter: { AthleteAnalyticsService.isTumblingSkill($0) })
            let jumpBreakdown = createSkillDetails(from: groupedPerformances, filter: { AthleteAnalyticsService.isJumpSkill($0) })
            let pyramidBreakdown = createSkillDetails(from: groupedPerformances, filter: { skillName in
                return groupedPerformances[skillName]?.first?.skill?.sectionName?.lowercased().contains("pyramid") ?? false
            })
            return AthleteSkillBreakdown(
                stuntBreakdown: stuntBreakdown,
                tumblingBreakdown: tumblingBreakdown,
                jumpBreakdown: jumpBreakdown,
                pyramidBreakdown: pyramidBreakdown
            )
        }

        private static func createSkillDetails(from groupedPerformances: [String: [SkillPerformance]], filter: (String) -> Bool) -> [SkillPerformanceDetail] {
            return groupedPerformances.compactMap { skillName, performances in
                guard filter(skillName) else { return nil }
                let attempts = performances.count
                let hits = performances.filter { $0.statusValue.isHit }.count
                let deductions = performances.reduce(0.0) { $0 + max($1.deductionValue, 0) }
                let hitRate = attempts > 0 ? Double(hits) / Double(attempts) : 0
                let lastPerformed = performances.compactMap { $0.session?.date }.max()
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

        private static func determineSkillType(_ skillName: String) -> String {
            if AthleteAnalyticsService.isStuntSkill(skillName) { return "Stunt" }
            if AthleteAnalyticsService.isTumblingSkill(skillName) { return "Tumbling" }
            if AthleteAnalyticsService.isJumpSkill(skillName) { return "Jump" }
            if AthleteAnalyticsService.isTossSkill(skillName) { return "Toss" }
            return "Other"
        }

        private static func calculateSkillImprovementTrend(skillPerformances: [SkillPerformance]) -> Double {
            guard skillPerformances.count >= 3 else { return 0.0 }
            let sortedPerformances = skillPerformances.sorted { ($0.session?.date ?? Date.distantPast) < ($1.session?.date ?? Date.distantPast) }
            let midPoint = sortedPerformances.count / 2
            let firstHalf = Array(sortedPerformances.prefix(midPoint))
            let secondHalf = Array(sortedPerformances.suffix(midPoint))
            let firstHalfHitRate = firstHalf.isEmpty ? 0 : Double(firstHalf.filter { $0.statusValue.isHit }.count) / Double(firstHalf.count)
            let secondHalfHitRate = secondHalf.isEmpty ? 0 : Double(secondHalf.filter { $0.statusValue.isHit }.count) / Double(secondHalf.count)
            return max(-1, min(1, secondHalfHitRate - firstHalfHitRate))
        }
    }

    private struct TrendsCalculator {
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
            let groupedBySession = Dictionary(grouping: performances) { $0.session?.date ?? Date.distantPast }
            let performanceOverTime: [PerformanceDataPoint] = groupedBySession.compactMap { date, sessionPerformances in
                let hits = sessionPerformances.filter { $0.statusValue.isHit }.count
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

        private static func calculateConsistencyTrend(from dataPoints: [PerformanceDataPoint]) -> Double {
            guard dataPoints.count >= 3 else { return 0.5 }
            let hitRates = dataPoints.map { $0.hitRate }
            let mean = hitRates.reduce(0, +) / Double(hitRates.count)
            let variance = hitRates.reduce(0) { $0 + pow($1 - mean, 2) } / Double(hitRates.count)
            return max(0, 1.0 - sqrt(variance))
        }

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

        private static func calculateSkillProgression(from performances: Set<SkillPerformance>) -> [SkillProgressionPoint] {
            let skillGroups = Dictionary(grouping: performances) { $0.displaySkillName }
            return skillGroups.flatMap { skillName, skillPerformances in
                let sortedPerformances = skillPerformances.sorted { ($0.session?.date ?? Date.distantPast) < ($1.session?.date ?? Date.distantPast) }
                return stride(from: 0, to: sortedPerformances.count, by: max(1, sortedPerformances.count / 5))
                    .compactMap { (index: Int) -> SkillProgressionPoint? in
                        guard index < sortedPerformances.count else { return nil }
                        let performance = sortedPerformances[index]
                        let performancesToDate = Array(sortedPerformances[0...index])
                        let hits = performancesToDate.filter { $0.statusValue.isHit }.count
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

    private struct CompetitiveCalculator {
        static func calculate(for athlete: Athlete, team: Team) -> AthleteCompetitiveMetrics {
            guard let performances = athlete.performances as? Set<SkillPerformance> else {
                return createEmptyCompetitiveMetrics()
            }

            let seasonAttempts = performances.count
            let seasonHits = performances.filter { $0.statusValue.isHit }.count
            let seasonDeductions = performances.reduce(0.0) { $0 + max($1.deductionValue, 0) }

            let sessionPerformances = Dictionary(grouping: performances) { $0.session?.date ?? Date.distantPast }
            let bestSessionHitRate = sessionPerformances.values.map { sessionPerfs in
                let hits = sessionPerfs.filter { $0.statusValue.isHit }.count
                return !sessionPerfs.isEmpty ? Double(hits) / Double(sessionPerfs.count) : 0
            }.max() ?? 0

            let mostAttemptsInSession = sessionPerformances.values.map { $0.count }.max() ?? 0
            let longestHitStreak = calculateLongestHitStreak(from: performances)

            let teamRankHitRate = calculateTeamRanking(for: athlete, team: team, metric: .hitRate)
            let teamRankConsistency = calculateTeamRanking(for: athlete, team: team, metric: .consistency)
            let teamRankWorkload = calculateTeamRanking(for: athlete, team: team, metric: .workload)

            let valorRating = calculateValorRating(performances: performances, attempts: seasonAttempts, hits: seasonHits)
            let clutchRating = PerformanceCalculator.calculateClutchFactor(from: performances) * 100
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
                bestPerformanceDate: sessionPerformances.keys.max(),
                teamRankHitRate: teamRankHitRate,
                teamRankConsistency: teamRankConsistency,
                teamRankWorkload: teamRankWorkload,
                valorRating: valorRating,
                clutchRating: clutchRating,
                versatilityScore: versatilityScore,
                leadershipScore: leadershipScore
            )
        }

        private static func createEmptyCompetitiveMetrics() -> AthleteCompetitiveMetrics {
            return AthleteCompetitiveMetrics(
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

        private static func calculateLongestHitStreak(from performances: Set<SkillPerformance>) -> Int {
            let sortedPerformances = performances.sorted { ($0.session?.date ?? Date.distantPast) < ($1.session?.date ?? Date.distantPast) }
            var currentStreak = 0
            var maxStreak = 0
            for performance in sortedPerformances {
                if performance.statusValue.isHit {
                    currentStreak += 1
                    maxStreak = max(maxStreak, currentStreak)
                } else {
                    currentStreak = 0
                }
            }
            return maxStreak
        }

        private static func calculateTeamRanking(for athlete: Athlete, team: Team, metric: RankingMetric) -> Int {
            guard let allAthletes = team.athletes as? Set<Athlete>, allAthletes.count > 1 else { return 1 }
            let sortedAthletes = allAthletes.sorted { lhs, rhs in
                getMetricValue(for: lhs, metric: metric) > getMetricValue(for: rhs, metric: metric)
            }
            return (sortedAthletes.firstIndex { $0.objectID == athlete.objectID } ?? 0) + 1
        }

        private static func getMetricValue(for athlete: Athlete, metric: RankingMetric) -> Double {
            switch metric {
            case .hitRate:
                guard let performances = athlete.performances as? Set<SkillPerformance>, !performances.isEmpty else { return 0 }
                let hits = performances.filter { $0.statusValue.isHit }.count
                return Double(hits) / Double(performances.count)
            case .consistency:
                guard let performances = athlete.performances as? Set<SkillPerformance> else { return 0 }
                return PerformanceCalculator.calculateConsistency(from: performances)
            case .workload:
                guard let skills = athlete.skills as? Set<Skill> else { return 0 }
                return Double(skills.count)
            }
        }

        private static func calculateSeasonsPlayed(for athlete: Athlete) -> Int {
            guard let performances = athlete.performances as? Set<SkillPerformance> else { return 1 }
            let sessionDates = Set(performances.compactMap { $0.session?.date })
            let sortedDates = sessionDates.sorted()
            guard let first = sortedDates.first, let last = sortedDates.last else { return 1 }
            let timeSpan = last.timeIntervalSince(first)
            let monthsSpan = timeSpan / (30 * 24 * 60 * 60)
            return max(1, Int(monthsSpan / 6) + 1)
        }

        private static func calculateValorRating(performances: Set<SkillPerformance>, attempts: Int, hits: Int) -> Double {
            guard attempts > 0 else { return 0 }
            let hitRate = Double(hits) / Double(attempts)
            let attemptMultiplier = min(Double(attempts) / 100.0, 2.0)
            return (hitRate * 100) * attemptMultiplier
        }

        private static func calculateVersatilityScore(for athlete: Athlete) -> Double {
            guard let skills = athlete.skills as? Set<Skill> else { return 0 }
            let types = skills.compactMap { $0.name?.lowercased() }
            var buckets: Set<String> = []
            for name in types {
                if AthleteAnalyticsService.isStuntSkill(name) { buckets.insert("stunt") }
                else if AthleteAnalyticsService.isTumblingSkill(name) { buckets.insert("tumbling") }
                else if AthleteAnalyticsService.isJumpSkill(name) { buckets.insert("jump") }
                else if AthleteAnalyticsService.isTossSkill(name) { buckets.insert("toss") }
                else { buckets.insert("other") }
            }
            return Double(buckets.count) * 20
        }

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
    
    /// Generate comprehensive performance profile for an athlete
    func generatePerformanceProfile(for athlete: Athlete) async -> AthletePerformanceProfile? {
        guard let team = athlete.team else { return nil }
        
        isCalculating = true
        defer { isCalculating = false }
        
        return await withCheckedContinuation { continuation in
            Task.detached { [weak self] in
                guard let self = self else {
                    continuation.resume(returning: nil)
                    return
                }
                do {
                    let profile = try await self.buildProfileOnBackground(
                        athleteID: athlete.objectID,
                        teamID: team.objectID
                    )
                    await MainActor.run {
                        self.lastCalculated = Date()
                        continuation.resume(returning: profile)
                    }
                } catch {
                    await MainActor.run { continuation.resume(returning: nil) }
                }
            }
        }
    }

    // MARK: - Background Build Helpers
    
    nonisolated private func buildProfileOnBackground(athleteID: NSManagedObjectID, teamID: NSManagedObjectID) async throws -> AthletePerformanceProfile {
        try await BackgroundContextPool.shared.performWithBackgroundContext { backgroundContext in
            try self.buildProfile(in: backgroundContext, athleteID: athleteID, teamID: teamID)
        }
    }

    nonisolated private func buildProfile(in context: NSManagedObjectContext, athleteID: NSManagedObjectID, teamID: NSManagedObjectID) throws -> AthletePerformanceProfile {
        guard let athleteInContext = context.object(with: athleteID) as? Athlete,
              let teamInContext = context.object(with: teamID) as? Team else {
            throw NSError(domain: "Analytics", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to resolve athlete context"])
        }
        
        // Force Core Data to load the athlete's properties by accessing them
        // This ensures the athlete object is fully loaded and not a fault
        _ = athleteInContext.id
        _ = athleteInContext.name
        // Don't access athleteInContext.team to avoid cross-context issues
        
        let localService = AthleteAnalyticsService(context: context)
        let workload = localService.calculateWorkload(for: athleteInContext)
        let performanceStats = localService.calculatePerformanceStats(for: athleteInContext)
        let skillBreakdown = localService.calculateSkillBreakdown(for: athleteInContext)
        let trendsData = localService.calculateTrendsData(for: athleteInContext)
        let competitiveMetrics = localService.calculateCompetitiveMetrics(for: athleteInContext, team: teamInContext)
        return AthletePerformanceProfile(
            athleteID: athleteID,
            athleteName: athleteInContext.name ?? "Unknown Athlete",
            workload: workload,
            performanceStats: performanceStats,
            skillBreakdown: skillBreakdown,
            trendsData: trendsData,
            competitiveMetrics: competitiveMetrics
        )
    }
    
    // MARK: - Private Calculation Methods
    
    nonisolated private func calculateWorkload(for athlete: Athlete) -> AthleteWorkload {
        return WorkloadCalculator.calculate(for: athlete)
    }
    
    nonisolated private func calculatePerformanceStats(for athlete: Athlete) -> AthletePerformanceStats {
        return PerformanceCalculator.calculate(for: athlete)
    }
    
    nonisolated private func calculateSkillBreakdown(for athlete: Athlete) -> AthleteSkillBreakdown {
        return SkillBreakdownCalculator.calculate(for: athlete)
    }
    
    nonisolated private func calculateTrendsData(for athlete: Athlete) -> AthleteTrendsData {
        return TrendsCalculator.calculate(for: athlete)
    }
    
    nonisolated private func calculateCompetitiveMetrics(for athlete: Athlete, team: Team) -> AthleteCompetitiveMetrics {
        return CompetitiveCalculator.calculate(for: athlete, team: team)
    }
    
    // MARK: - Helper Methods
    
    // MARK: - Static Utility Methods
    
    nonisolated static func calculateOverallRating(hitRate: Double, consistency: Double, totalSkills: Int, improvementTrend: Double) -> Double {
        let hitRateScore = hitRate * 30
        let consistencyScore = consistency * 25
        let workloadScore = min(Double(totalSkills) / 10.0, 1.0) * 20
        let improvementScore = improvementTrend * 25
        return hitRateScore + consistencyScore + workloadScore + improvementScore
    }
    
    nonisolated static func calculateMVPProbability(bestHitRate: Double, teamRankConsistency: Int, seasonAttempts: Int, leadershipScore: Double) -> Double {
        let performanceWeight = 0.4
        let consistencyWeight = 0.3
        let workloadWeight = 0.2
        let leadershipWeight = 0.1
        
        let performanceScore = min(bestHitRate * 100, 100) / 100
        let consistencyScore = min(100 - Double(teamRankConsistency * 10), 100) / 100
        let workloadScore = min(Double(seasonAttempts) / 500, 1.0)
        let leadershipNorm = leadershipScore / 100
        
        return (performanceScore * performanceWeight) + 
               (consistencyScore * consistencyWeight) + 
               (workloadScore * workloadWeight) + 
               (leadershipNorm * leadershipWeight)
    }
    
    nonisolated static func isStuntSkill(_ skillName: String) -> Bool {
        return OfficialSkillsData.shared.isStuntSkill(skillName)
    }
    
    nonisolated static func isTumblingSkill(_ skillName: String) -> Bool {
        return OfficialSkillsData.shared.isTumblingSkill(skillName)
    }
    
    nonisolated static func isRunningTumbling(_ skillName: String) -> Bool {
        return OfficialSkillsData.shared.isRunningTumblingSkill(skillName)
    }
    
    nonisolated static func isJumpSkill(_ skillName: String) -> Bool {
        return OfficialSkillsData.shared.isJumpSkill(skillName)
    }
    
    nonisolated static func isTossSkill(_ skillName: String) -> Bool {
        return OfficialSkillsData.shared.isTossSkill(skillName)
    }
    
    nonisolated static func isPyramidSkill(_ sectionName: String) -> Bool {
        return sectionName.lowercased().contains("pyramid")
    }
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    // MARK: - Helper Methods
    
    
    
    
    
    
    
    nonisolated private func calculateSkillImprovementTrend(skillPerformances: [SkillPerformance]) -> Double {
        guard skillPerformances.count >= 3 else { return 0.0 }
        
        let sortedPerformances = skillPerformances.sorted { 
            ($0.session?.date ?? Date.distantPast) < ($1.session?.date ?? Date.distantPast) 
        }
        
        // Calculate hit rate for first half vs second half
        let midPoint = sortedPerformances.count / 2
        let firstHalf = Array(sortedPerformances.prefix(midPoint))
        let secondHalf = Array(sortedPerformances.suffix(midPoint))
        
        let firstHalfHitRate = firstHalf.isEmpty ? 0 : Double(firstHalf.filter { $0.statusValue.isHit }.count) / Double(firstHalf.count)
        let secondHalfHitRate = secondHalf.isEmpty ? 0 : Double(secondHalf.filter { $0.statusValue.isHit }.count) / Double(secondHalf.count)
        
        // Return improvement trend (-1 to 1, positive is improving)
        return max(-1, min(1, secondHalfHitRate - firstHalfHitRate))
    }
}
// swiftlint:enable type_body_length

    
