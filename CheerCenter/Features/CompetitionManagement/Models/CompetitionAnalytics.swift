import CheerRulesKit
import Foundation

// MARK: - Skill Group

/// Groups score categories for aggregated analytics
enum SkillGroup: String, CaseIterable, Identifiable {
    case stunts = "Stunts"
    case pyramid = "Pyramid"
    case tosses = "Tosses"
    case jumps = "Jumps"
    case standingTumbling = "Standing Tumbling"
    case runningTumbling = "Running Tumbling"
    case overall = "Overall"

    var id: String { rawValue }

    /// Returns the categories belonging to this skill group
    var categories: [ScoreCategory] {
        switch self {
        case .stunts:
            return [.stuntDifficulty, .stuntDOD, .stuntMPD, .stuntExecution, .stuntDrivers]
        case .pyramid:
            return [.pyramidDifficulty, .pyramidExecution]
        case .tosses:
            return [.tossesDifficulty, .tossesExecution]
        case .jumps:
            return [.jumpsDifficulty, .jumpsExecution]
        case .standingTumbling:
            return [.standingTumblingDifficulty, .standingTumblingDOD, .standingTumblingExecution]
        case .runningTumbling:
            return [
                .runningTumblingDifficulty, .runningTumblingDOD, .runningTumblingMPD,
                .runningTumblingExecution,
            ]
        case .overall:
            return [
                .formationsTransitions, .routineCreativity, .danceDifficulty, .danceExecution,
                .showmanship,
            ]
        }
    }

    /// Get the skill group for a given category
    static func group(for category: ScoreCategory) -> SkillGroup? {
        allCases.first { $0.categories.contains(category) }
    }
}

// MARK: - Score Analytics Item

/// Analytics data for a single score category
struct ScoreAnalyticsItem: Identifiable {
    let id: String
    let category: ScoreCategory
    let group: SkillGroup
    let label: String
    let current: Double
    let maxScore: Double
    let baseSubtraction: Double

    /// Score earned above the base (controllable points earned)
    var displayCurrent: Double {
        Swift.max(0, current - baseSubtraction)
    }

    /// Maximum controllable points available
    var displayMax: Double {
        Swift.max(0.1, maxScore - baseSubtraction)
    }

    /// Points lost from the controllable maximum
    var lost: Double {
        Swift.max(0, displayMax - displayCurrent)
    }

    /// Percentage of controllable points earned
    var percentage: Int {
        guard displayMax > 0 else { return 0 }
        return Int((displayCurrent / displayMax) * 100)
    }
}

// MARK: - Group Proficiency

/// Aggregated proficiency data for a skill group
struct GroupProficiency: Identifiable {
    let id: String
    let group: SkillGroup
    let percentage: Int
    let totalEarned: Double
    let totalMax: Double

    init(group: SkillGroup, items: [ScoreAnalyticsItem]) {
        self.id = group.rawValue
        self.group = group
        let earned = items.reduce(0) { $0 + $1.displayCurrent }
        let maxVal = items.reduce(0) { $0 + $1.displayMax }
        self.totalEarned = earned
        self.totalMax = maxVal
        self.percentage = maxVal > 0 ? Int((earned / maxVal) * 100) : 0
    }
}

// MARK: - Competition Analytics

/// Analytics engine for competition score analysis
struct CompetitionAnalytics {
    /// Transform score sheets into analytics items
    static func analyzeScores(_ scoreSheets: [ScoreSheet]) -> [ScoreAnalyticsItem] {
        scoreSheets.compactMap { sheet -> ScoreAnalyticsItem? in
            let category = sheet.categoryEnum
            guard let group = SkillGroup.group(for: category) else { return nil }

            return ScoreAnalyticsItem(
                id: sheet.id?.uuidString ?? UUID().uuidString,
                category: category,
                group: group,
                label: category.rawValue,
                current: sheet.finalScore,
                maxScore: sheet.maxScore,
                baseSubtraction: category.baseSubtraction
            )
        }
    }

    /// Transform form data into analytics items (for live preview)
    static func analyzeFormData(
        _ scoreSheets: [CompetitionViewModel.ScoreSheetFormData]
    ) -> [ScoreAnalyticsItem] {
        scoreSheets.compactMap { sheet -> ScoreAnalyticsItem? in
            let category = sheet.category
            guard let group = SkillGroup.group(for: category) else { return nil }

            return ScoreAnalyticsItem(
                id: sheet.id.uuidString,
                category: category,
                group: group,
                label: category.rawValue,
                current: sheet.rawScore,
                maxScore: sheet.maxScore,
                baseSubtraction: category.baseSubtraction
            )
        }
    }

    /// Group analytics items by skill group and calculate proficiency
    static func calculateGroupProficiency(_ items: [ScoreAnalyticsItem]) -> [GroupProficiency] {
        SkillGroup.allCases.compactMap { group -> GroupProficiency? in
            let groupItems = items.filter { $0.group == group }
            guard !groupItems.isEmpty else { return nil }
            return GroupProficiency(group: group, items: groupItems)
        }
    }

    /// Get priority targets - areas with highest point loss
    static func priorityTargets(_ items: [ScoreAnalyticsItem], limit: Int = 4)
        -> [ScoreAnalyticsItem] {
        Array(
            items
                .filter { $0.lost > 0 }
                .sorted { $0.lost > $1.lost }
                .prefix(limit)
        )
    }
}

// MARK: - Seasonal Analytics

/// Aggregated analytics across multiple competitions
struct SeasonalAnalytics {
    let competitions: [Competition]
    let averageScoreByCategory: [ScoreCategory: Double]
    let totalDeductionsByType: [PerformanceStatus: Double]
    let bestCompetition: Competition?
    let worstCompetition: Competition?
    let averageTotalScore: Double
    let trendData: [CategoryTrend]

    struct CategoryTrend: Identifiable {
        let id: String
        let category: ScoreCategory
        let trend: Double  // Positive = improving, negative = declining
        let latestScore: Double
        let averageScore: Double
    }

    init(competitions: [Competition]) {
        self.competitions = competitions.sorted {
            ($0.date ?? .distantPast) < ($1.date ?? .distantPast)
        }

        // ⚡ Bolt: Consolidate multiple O(N) Core Data array traversals into a single pass
        var categoryTotals: [ScoreCategory: (sum: Double, count: Int)] = [:]
        var deductionTotals: [PerformanceStatus: Double] = [:]
        var totalScoreSum: Double = 0
        var bestComp: Competition?
        var worstComp: Competition?

        for competition in competitions {
            let score = competition.totalScore
            totalScoreSum += score

            if bestComp == nil || score > (bestComp?.totalScore ?? 0) {
                bestComp = competition
            }
            if worstComp == nil || score < (worstComp?.totalScore ?? 0) {
                worstComp = competition
            }

            for sheet in competition.scoreSheetsArray {
                let category = sheet.categoryEnum
                let existing = categoryTotals[category] ?? (0, 0)
                categoryTotals[category] = (existing.sum + sheet.finalScore, existing.count + 1)
            }

            for deduction in competition.deductionsArray {
                let status = deduction.performanceStatus
                deductionTotals[status] = (deductionTotals[status] ?? 0) + deduction.amount
            }
        }

        self.averageScoreByCategory = categoryTotals.mapValues { $0.sum / Double($0.count) }
        self.totalDeductionsByType = deductionTotals
        self.bestCompetition = bestComp
        self.worstCompetition = worstComp
        self.averageTotalScore = competitions.isEmpty ? 0 : totalScoreSum / Double(competitions.count)

        // Calculate trends (comparing latest to average)
        var trends: [CategoryTrend] = []
        for (category, avgScore) in averageScoreByCategory {
            // Get most recent score for this category
            if let latestCompetition = self.competitions.last,
                let latestSheet = latestCompetition.scoreSheetsArray.first(where: {
                    $0.categoryEnum == category
                }) {
                let trend = latestSheet.finalScore - avgScore
                trends.append(
                    CategoryTrend(
                        id: category.rawValue,
                        category: category,
                        trend: trend,
                        latestScore: latestSheet.finalScore,
                        averageScore: avgScore
                    ))
            }
        }
        self.trendData = trends.sorted { abs($0.trend) > abs($1.trend) }
    }
}
