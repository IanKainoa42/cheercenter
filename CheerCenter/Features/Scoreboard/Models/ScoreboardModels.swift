//
//  ScoreboardModels.swift
//  CheerCenter
//

import CheerRulesKit
import Foundation

enum ScoreboardCategory: String, CaseIterable, Codable, Identifiable, Hashable, Sendable {
    case stunts
    case pyramid
    case tosses
    case standingTumbling
    case runningTumbling
    case jumps

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .stunts: return "Stunts"
        case .pyramid: return "Pyramid"
        case .tosses: return "Tosses"
        case .standingTumbling: return "Standing Tumbling"
        case .runningTumbling: return "Running Tumbling"
        case .jumps: return "Jumps"
        }
    }

    var isGroupBased: Bool {
        switch self {
        case .stunts, .pyramid, .tosses: return true
        case .standingTumbling, .runningTumbling, .jumps: return false
        }
    }
}

// MARK: - Routine Entry Models

struct RoutineSkillEntry: Identifiable, Codable, Equatable, Hashable {
    var id: UUID = UUID()
    var name: String
    var category: ScoreboardCategory
    var tierRaw: String
    /// Groups for stunts/pyramid/tosses; athletes for standing/running tumbling.
    var count: Int
    var isLevelAppropriate: Bool = true
    /// Only used for Tosses: true = all tosses performed in the same section (2.0 vs 1.5).
    var tossInSameSection: Bool = true

    var tier: SkillTier {
        get { SkillTier(rawValue: tierRaw) ?? .level }
        set { tierRaw = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        name: String,
        category: ScoreboardCategory,
        tier: SkillTier,
        count: Int,
        isLevelAppropriate: Bool = true,
        tossInSameSection: Bool = true
    ) {
        self.id = id
        self.name = name
        self.category = category
        self.tierRaw = tier.rawValue
        self.count = count
        self.isLevelAppropriate = isLevelAppropriate
        self.tossInSameSection = tossInSameSection
    }
}

struct ScoreboardTeam: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var name: String
    var level: Int
    var athleteCount: Int
    var skills: [RoutineSkillEntry]
    var jumpBlock: JumpBlockConfiguration
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    var activeCategories: [ScoreboardCategory] {
        let base: [ScoreboardCategory] = [
            .stunts,
            .pyramid,
            .standingTumbling,
            .runningTumbling,
            .tosses,
            .jumps,
        ]
        if !ScoresheetConstants.isTossAllowed(forLevel: "L\(level)") {
            return base.filter { $0 != .tosses }
        }
        return base
    }

    func skills(in category: ScoreboardCategory) -> [RoutineSkillEntry] {
        skills.filter { $0.category == category }
    }

    var totalSkillEntries: Int {
        skills.count + (jumpBlock.isComplete ? jumpBlock.totalJumps : 0)
    }
}

// MARK: - Participation Thresholds

struct TeamThresholds: Equatable {
    let athleteCount: Int
    let buildingMajority: Int
    let buildingMost: Int
    let buildingMax: Int
    let tossMajority: Int
    let tumblingMajority: Int
    let tumblingMost: Int
    let tumblingMax: Int

    static func forTeamSize(_ rawCount: Int) -> TeamThresholds {
        let clamped = min(max(rawCount, 5), 38)
        let bRow = UnitedBuildingRubric.row(forAthleteCount: clamped)
            ?? UnitedBuildingRubric.StuntQuantityRow(
                athleteRange: 18...22, majorityGroups: 3, mostGroups: 4, maxGroups: 5
            )
        let tRow = UnitedBuildingRubric.tossRow(forAthleteCount: clamped)
            ?? UnitedBuildingRubric.TossQuantityRow(athleteRange: 18...22, majorityGroups: 3)
        let tumbRow = UnitedTumblingRubric.row(forAthleteCount: clamped)
            ?? UnitedTumblingRubric.QuantityRow(athleteRange: 18...22, majority: 9, most: 10, max: 18)

        return TeamThresholds(
            athleteCount: clamped,
            buildingMajority: bRow.majorityGroups,
            buildingMost: bRow.mostGroups,
            buildingMax: bRow.maxGroups,
            tossMajority: tRow.majorityGroups,
            tumblingMajority: tumbRow.majority,
            tumblingMost: tumbRow.most,
            tumblingMax: tumbRow.max
        )
    }

    func majority(for category: ScoreboardCategory) -> Int {
        switch category {
        case .stunts, .pyramid: return buildingMajority
        case .tosses: return tossMajority
        case .standingTumbling, .runningTumbling, .jumps: return tumblingMajority
        }
    }

    func most(for category: ScoreboardCategory) -> Int {
        switch category {
        case .stunts, .pyramid, .tosses: return buildingMost
        case .standingTumbling, .runningTumbling, .jumps: return tumblingMost
        }
    }

    func maxCount(for category: ScoreboardCategory) -> Int {
        switch category {
        case .stunts, .pyramid, .tosses: return buildingMax
        case .standingTumbling, .runningTumbling, .jumps: return tumblingMax
        }
    }

    func unitLabel(for category: ScoreboardCategory, plural: Bool = true) -> String {
        if category.isGroupBased {
            return plural ? "groups" : "group"
        }
        return plural ? "athletes" : "athlete"
    }
}

// MARK: - Evaluation Output

struct UpgradeAction: Identifiable, Equatable {
    let id: String
    let category: ScoreboardCategory
    let potentialGain: Double
    let title: String
    let detail: String
}

struct CategoryEvaluation: Identifiable {
    let category: ScoreboardCategory
    let score: CategoryScore
    let skillCount: Int
    let topUpgrade: UpgradeAction?
    let showsExtendedMetrics: Bool

    var id: String { category.rawValue }
    var pointsMissing: Double { max(0, score.maxTotal - score.total) }
    var isMaxed: Bool { pointsMissing < 0.05 && skillCount > 0 }
}

struct ScoreboardEvaluation {
    let teamSize: Int
    let thresholds: TeamThresholds
    let routineScore: RoutineScore
    let categories: [CategoryEvaluation]
    let upgrades: [UpgradeAction]
    let totalScore: Double
    let maxPossibleScore: Double

    var pointsLeftOnTable: Double {
        max(0, maxPossibleScore - totalScore)
    }

    var percentage: Double {
        maxPossibleScore > 0 ? (totalScore / maxPossibleScore) * 100 : 0
    }

    func category(_ type: ScoreboardCategory) -> CategoryEvaluation? {
        categories.first { $0.category == type }
    }
}

// MARK: - Pure Evaluator (CheerRulesKit Bridge)

enum ScoreboardEvaluator {
    static func evaluate(team: ScoreboardTeam, simulatedSize: Int? = nil) -> ScoreboardEvaluation {
        let size = min(max(simulatedSize ?? team.athleteCount, 5), 38)
        let thresholds = TeamThresholds.forTeamSize(size)
        let tossAllowed = ScoresheetConstants.isTossAllowed(forLevel: "L\(team.level)")

        let stuntSkills = team.skills(in: .stunts).map { entry in
            StuntSkill(
                skillId: entry.name.lowercased(),
                skillName: entry.name,
                tier: entry.tier,
                participants: entry.count,
                isLevelAppropriate: entry.isLevelAppropriate
            )
        }

        let pyramidSkills = team.skills(in: .pyramid).map { entry in
            PyramidSkill(
                skillId: entry.name.lowercased(),
                skillName: entry.name,
                tier: entry.tier,
                participants: entry.count,
                isLevelAppropriate: entry.isLevelAppropriate
            )
        }

        let standingPasses = team.skills(in: .standingTumbling).map { entry in
            StandingPass(
                skillId: entry.name.lowercased(),
                skillName: entry.name,
                tier: entry.tier,
                participants: entry.count,
                isLevelAppropriate: entry.isLevelAppropriate,
                athleteIDs: syntheticAthleteIDs(count: min(entry.count, size))
            )
        }

        let runningPasses = team.skills(in: .runningTumbling).map { entry in
            RunningPass(
                skillId: entry.name.lowercased(),
                skillName: entry.name,
                tier: entry.tier,
                participants: entry.count,
                isLevelAppropriate: entry.isLevelAppropriate,
                athleteIDs: syntheticAthleteIDs(count: min(entry.count, size))
            )
        }

        let tossSkills = team.skills(in: .tosses).enumerated().map { index, entry in
            TossSkill(
                skillId: entry.name.lowercased(),
                skillName: entry.name,
                tier: entry.tier,
                participants: entry.count,
                isLevelAppropriate: entry.isLevelAppropriate,
                sectionName: entry.tossInSameSection ? "Toss Section" : "Section \(index + 1)"
            )
        }

        let stuntsScore = stuntSkills.isEmpty
            ? emptyScore(maxDiff: 4.5, maxDoD: 0.8, maxMP: 0.7)
            : StuntsCalculations.calculateStuntsScore(skills: stuntSkills, teamSize: size)

        let pyramidScore = pyramidSkills.isEmpty
            ? emptyScore(maxDiff: 4.0, maxDoD: 0.0, maxMP: 0.0)
            : PyramidCalculations.calculatePyramidScore(skills: pyramidSkills, teamSize: size)

        let standingScore = standingPasses.isEmpty
            ? emptyScore(maxDiff: 3.0, maxDoD: 1.0, maxMP: 0.0)
            : StandingTumblingCalculations.calculateStandingTumblingScore(passes: standingPasses, teamSize: size)

        let runningScore = runningPasses.isEmpty
            ? emptyScore(maxDiff: 3.0, maxDoD: 0.5, maxMP: 0.5)
            : RunningTumblingCalculations.calculateRunningTumblingScore(passes: runningPasses, teamSize: size)

        let tossesScore: CategoryScore
        if !tossAllowed {
            tossesScore = emptyScore(maxDiff: 0.0, maxDoD: 0.0, maxMP: 0.0)
        } else if tossSkills.isEmpty {
            tossesScore = emptyScore(maxDiff: 2.0, maxDoD: 0.0, maxMP: 0.0)
        } else {
            tossesScore = TossesAndJumpsCalculations.calculateTossesScore(skills: tossSkills, teamSize: size)
        }

        let jumpsScore = team.jumpBlock.isComplete
            ? TossesAndJumpsCalculations.calculateJumpsScore(
                skills: [],
                teamSize: size,
                jumpBlockConfiguration: team.jumpBlock
            )
            : emptyScore(maxDiff: 2.0, maxDoD: 0.0, maxMP: 0.0)

        let routineScore = RoutineScore(
            standingTumbling: standingScore,
            runningTumbling: runningScore,
            stunts: stuntsScore,
            tosses: tossesScore,
            jumps: jumpsScore,
            pyramid: pyramidScore
        )

        let stuntUpgrades = buildStuntUpgrades(
            skills: stuntSkills, score: stuntsScore, thresholds: thresholds
        )
        let pyramidUpgrades = buildPyramidUpgrades(
            skills: pyramidSkills, score: pyramidScore
        )
        let standingUpgrades = buildStandingUpgrades(
            passes: standingPasses, score: standingScore, thresholds: thresholds
        )
        let runningUpgrades = buildRunningUpgrades(
            passes: runningPasses, score: runningScore, thresholds: thresholds
        )
        let tossUpgrades = tossAllowed
            ? buildTossUpgrades(skills: tossSkills, score: tossesScore, thresholds: thresholds)
            : []
        let jumpUpgrades = buildJumpUpgrades(
            jumpBlock: team.jumpBlock, score: jumpsScore, thresholds: thresholds
        )

        var categoryEvals: [CategoryEvaluation] = [
            CategoryEvaluation(
                category: .stunts,
                score: stuntsScore,
                skillCount: stuntSkills.count,
                topUpgrade: stuntUpgrades.first,
                showsExtendedMetrics: true
            ),
            CategoryEvaluation(
                category: .pyramid,
                score: pyramidScore,
                skillCount: pyramidSkills.count,
                topUpgrade: pyramidUpgrades.first,
                showsExtendedMetrics: false
            ),
            CategoryEvaluation(
                category: .standingTumbling,
                score: standingScore,
                skillCount: standingPasses.count,
                topUpgrade: standingUpgrades.first,
                showsExtendedMetrics: true
            ),
            CategoryEvaluation(
                category: .runningTumbling,
                score: runningScore,
                skillCount: runningPasses.count,
                topUpgrade: runningUpgrades.first,
                showsExtendedMetrics: true
            ),
        ]

        if tossAllowed {
            categoryEvals.append(
                CategoryEvaluation(
                    category: .tosses,
                    score: tossesScore,
                    skillCount: tossSkills.count,
                    topUpgrade: tossUpgrades.first,
                    showsExtendedMetrics: false
                )
            )
        }

        categoryEvals.append(
            CategoryEvaluation(
                category: .jumps,
                score: jumpsScore,
                skillCount: team.jumpBlock.isComplete ? team.jumpBlock.totalJumps : 0,
                topUpgrade: jumpUpgrades.first,
                showsExtendedMetrics: false
            )
        )

        let allUpgrades = (
            stuntUpgrades + pyramidUpgrades + standingUpgrades
                + runningUpgrades + tossUpgrades + jumpUpgrades
        )
        .filter { $0.potentialGain >= 0.05 }
        .sorted { $0.potentialGain > $1.potentialGain }

        let total = categoryEvals.reduce(0.0) { $0 + $1.score.total }
        let maxPossible = categoryEvals.reduce(0.0) { $0 + $1.score.maxTotal }

        return ScoreboardEvaluation(
            teamSize: size,
            thresholds: thresholds,
            routineScore: routineScore,
            categories: categoryEvals,
            upgrades: allUpgrades,
            totalScore: total,
            maxPossibleScore: maxPossible
        )
    }

    private static func emptyScore(maxDiff: Double, maxDoD: Double, maxMP: Double) -> CategoryScore {
        CategoryScore(
            difficulty: 0,
            degreeOfDifficulty: 0,
            maxParticipationBonus: 0,
            maxDifficulty: maxDiff,
            maxDegreeOfDifficulty: maxDoD,
            maxParticipationBonusPossible: maxMP
        )
    }

    private static func syntheticAthleteIDs(count: Int) -> Set<String> {
        guard count > 0 else { return [] }
        return Set((1...count).map { "athlete-\($0)" })
    }

    // MARK: - Actionable Upgrade Generators

    private static func buildStuntUpgrades(
        skills: [StuntSkill],
        score: CategoryScore,
        thresholds: TeamThresholds
    ) -> [UpgradeAction] {
        var actions: [UpgradeAction] = []
        let maj = thresholds.buildingMajority
        let most = thresholds.buildingMost
        let maxG = thresholds.buildingMax

        if score.difficulty < 4.5 {
            let uniqueByMaj = Set(skills.filter { $0.participants >= maj && $0.isLevelAppropriate }.map(\.skillId)).count
            let needed = max(1, 4 - uniqueByMaj)
            let gain = 4.5 - score.difficulty
            actions.append(
                UpgradeAction(
                    id: "stunt-diff",
                    category: .stunts,
                    potentialGain: gain,
                    title: "Add \(needed) more distinct level stunt\(needed == 1 ? "" : "s") by \(maj)+ groups",
                    detail: "4 different level-appropriate stunts by MAJORITY (\(maj) groups) maxes Stunt Difficulty at 4.5."
                )
            )
        }

        if score.degreeOfDifficulty < 0.8 {
            let gain = 0.8 - score.degreeOfDifficulty
            actions.append(
                UpgradeAction(
                    id: "stunt-dod",
                    category: .stunts,
                    potentialGain: gain,
                    title: "Upgrade stunt DoD with Elite skills by \(maj)+ groups",
                    detail: "4 distinct Elite stunts performed by MAJORITY (\(maj) groups) maxes Stunt DoD at 0.8 (0.2 each)."
                )
            )
        }

        if score.maxParticipationBonus < 0.7 {
            let gain = 0.7 - score.maxParticipationBonus
            let nextStep = score.maxParticipationBonus < 0.5
                ? "Have MOST (\(most) groups) or MAX (\(maxG) groups) hit an Elite stunt"
                : "Push 1 Elite stunt from MOST (\(most)) to MAX (\(maxG) groups)"
            actions.append(
                UpgradeAction(
                    id: "stunt-mp",
                    category: .stunts,
                    potentialGain: gain,
                    title: nextStep,
                    detail: "An Elite stunt performed by MAX (\(maxG) groups) earns the full 0.7 Max Participation driver."
                )
            )
        }

        return actions.sorted { $0.potentialGain > $1.potentialGain }
    }

    private static func buildPyramidUpgrades(
        skills: [PyramidSkill],
        score: CategoryScore
    ) -> [UpgradeAction] {
        guard score.total < 3.85 else { return [] }
        let levelCount = skills.filter(\.isLevelAppropriate).count
        let gain = max(0, 4.0 - score.total)
        if levelCount < 4 {
            let needed = 4 - levelCount
            return [
                UpgradeAction(
                    id: "pyr-high",
                    category: .pyramid,
                    potentialGain: gain,
                    title: "Add \(needed) more level-appropriate pyramid skill\(needed == 1 ? "" : "s")",
                    detail: "4+ level-appropriate skills across 2+ structures unlocks the High Pyramid range (3.6–4.0)."
                ),
            ]
        }
        return [
            UpgradeAction(
                id: "pyr-depth",
                category: .pyramid,
                potentialGain: gain,
                title: "Deepen pyramid variety & transitions",
                detail: "You're in the High range (3.6–4.0). Adding connected level transitions pushes you toward 4.0."
            ),
        ]
    }

    private static func buildStandingUpgrades(
        passes: [StandingPass],
        score: CategoryScore,
        thresholds: TeamThresholds
    ) -> [UpgradeAction] {
        var actions: [UpgradeAction] = []
        let maj = thresholds.tumblingMajority
        let most = thresholds.tumblingMost

        if score.difficulty < 3.0 {
            let gain = 3.0 - score.difficulty
            actions.append(
                UpgradeAction(
                    id: "stand-diff",
                    category: .standingTumbling,
                    potentialGain: gain,
                    title: "Hit a level standing pass with MOST (\(most)+ athletes)",
                    detail: "Getting \(most) athletes on a level-appropriate standing pass maxes Difficulty at 3.0."
                )
            )
        }

        if score.degreeOfDifficulty < 1.0 {
            let gain = 1.0 - score.degreeOfDifficulty
            actions.append(
                UpgradeAction(
                    id: "stand-dod",
                    category: .standingTumbling,
                    potentialGain: gain,
                    title: "Pair an Elite pass by MOST (\(most)) + Adv/Elite by MAJ (\(maj))",
                    detail: "Two distinct passes — Elite by MOST (+0.6) and Advanced/Elite by MAJORITY (+0.4) — max Standing DoD at 1.0."
                )
            )
        }

        return actions.sorted { $0.potentialGain > $1.potentialGain }
    }

    private static func buildRunningUpgrades(
        passes: [RunningPass],
        score: CategoryScore,
        thresholds: TeamThresholds
    ) -> [UpgradeAction] {
        var actions: [UpgradeAction] = []
        let most = thresholds.tumblingMost
        let maxA = thresholds.tumblingMax

        if score.difficulty < 3.0 {
            let gain = 3.0 - score.difficulty
            actions.append(
                UpgradeAction(
                    id: "run-diff",
                    category: .runningTumbling,
                    potentialGain: gain,
                    title: "Get MOST (\(most)+ athletes) on a level running pass",
                    detail: "Reaching MOST (\(most) athletes) on a level-appropriate running pass maxes Difficulty at 3.0."
                )
            )
        }

        if score.degreeOfDifficulty < 0.5 {
            let gain = 0.5 - score.degreeOfDifficulty
            actions.append(
                UpgradeAction(
                    id: "run-dod",
                    category: .runningTumbling,
                    potentialGain: gain,
                    title: "Upgrade running pass to Elite by MOST (\(most) athletes)",
                    detail: "MOST (\(most) athletes) throwing an Elite running pass maxes Running DoD at 0.5 (vs 0.3 for Advanced)."
                )
            )
        }

        if score.maxParticipationBonus < 0.5 {
            let gain = 0.5 - score.maxParticipationBonus
            actions.append(
                UpgradeAction(
                    id: "run-mp",
                    category: .runningTumbling,
                    potentialGain: gain,
                    title: "Reach MAX (\(maxA) athletes) on Advanced/Elite running",
                    detail: "MAX (\(maxA) athletes) performing Advanced or Elite running passes earns the full 0.5 Max Participation bonus."
                )
            )
        }

        return actions.sorted { $0.potentialGain > $1.potentialGain }
    }

    private static func buildTossUpgrades(
        skills: [TossSkill],
        score: CategoryScore,
        thresholds: TeamThresholds
    ) -> [UpgradeAction] {
        guard score.total < 2.0 else { return [] }
        let maj = thresholds.tossMajority
        let gain = 2.0 - score.total
        if score.total >= 1.5 {
            return [
                UpgradeAction(
                    id: "toss-section",
                    category: .tosses,
                    potentialGain: gain,
                    title: "Put level tosses in the same routine section",
                    detail: "Performing MAJORITY (\(maj) groups) level tosses in the same section bumps Tosses from 1.5 to 2.0."
                ),
            ]
        }
        return [
            UpgradeAction(
                id: "toss-maj",
                category: .tosses,
                potentialGain: gain,
                title: "Throw a level toss by MAJORITY (\(maj)+ groups) in one section",
                detail: "\(maj) groups performing a level-appropriate toss together maxes Tosses at 2.0."
            ),
        ]
    }

    private static func buildJumpUpgrades(
        jumpBlock: JumpBlockConfiguration,
        score: CategoryScore,
        thresholds: TeamThresholds
    ) -> [UpgradeAction] {
        guard score.total < 2.0 else { return [] }
        let maxA = thresholds.tumblingMax
        let gain = 2.0 - score.total
        if !jumpBlock.isComplete {
            return [
                UpgradeAction(
                    id: "jump-setup",
                    category: .jumps,
                    potentialGain: gain,
                    title: "Set a 3-jump block with variety by MAX (\(maxA) athletes)",
                    detail: "A Triple or Double+Single jump block with 2+ jump types by MAX earns the full 2.0."
                ),
            ]
        }
        if jumpBlock.blockType == .doubleOnly {
            return [
                UpgradeAction(
                    id: "jump-third",
                    category: .jumps,
                    potentialGain: gain,
                    title: "Add a 3rd jump with variety (Triple or Double + Single)",
                    detail: "Upgrading from 2 jumps to 3 jumps with at least 2 different jump types adds +0.5."
                ),
            ]
        }
        return [
            UpgradeAction(
                id: "jump-variety",
                category: .jumps,
                potentialGain: gain,
                title: "Mix in a 2nd jump type (e.g. Pike or Hurdler)",
                detail: "3 identical jumps cap at 1.5. Adding variety unlocks the full 2.0."
            ),
        ]
    }
}

// MARK: - Sample Team Templates

extension ScoreboardTeam {
    static func sampleLevel4() -> ScoreboardTeam {
        ScoreboardTeam(
            name: "Senior Black",
            level: 4,
            athleteCount: 19,
            skills: [
                RoutineSkillEntry(
                    name: "Switch up to extended 1 leg stunt",
                    category: .stunts,
                    tier: .level,
                    count: 4
                ),
                RoutineSkillEntry(
                    name: "Tic toc prep level to extended 1 leg stunt (low to high)",
                    category: .stunts,
                    tier: .advanced,
                    count: 4
                ),
                RoutineSkillEntry(
                    name: "Tic toc extension to extended 1 leg stunt (high to high)",
                    category: .stunts,
                    tier: .elite,
                    count: 4
                ),
                RoutineSkillEntry(
                    name: "Braced flip to extended stunt",
                    category: .pyramid,
                    tier: .elite,
                    count: 3
                ),
                RoutineSkillEntry(
                    name: "Extended 1 leg pyramid structure",
                    category: .pyramid,
                    tier: .advanced,
                    count: 3
                ),
                RoutineSkillEntry(
                    name: "Braced inversion to extended stunt",
                    category: .pyramid,
                    tier: .level,
                    count: 3
                ),
                RoutineSkillEntry(
                    name: "Standing Back Handspring Series to Back Tuck",
                    category: .standingTumbling,
                    tier: .advanced,
                    count: 10
                ),
                RoutineSkillEntry(
                    name: "Standing Back Tuck",
                    category: .standingTumbling,
                    tier: .level,
                    count: 12
                ),
                RoutineSkillEntry(
                    name: "Round Off Back Handspring Layout",
                    category: .runningTumbling,
                    tier: .advanced,
                    count: 14
                ),
                RoutineSkillEntry(
                    name: "Kick Full Basket Toss",
                    category: .tosses,
                    tier: .elite,
                    count: 3,
                    tossInSameSection: true
                ),
            ],
            jumpBlock: JumpBlockConfiguration(
                blockType: .triple,
                jump1: "Toe Touch",
                jump2: "Toe Touch",
                jump3: "Toe Touch"
            )
        )
    }
}
