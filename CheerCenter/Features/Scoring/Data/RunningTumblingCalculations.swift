import Foundation

// MARK: - Running Tumbling Calculations

/// Calculate running tumbling degree of difficulty (0-0.5)
/// MOST performs Advanced Level Appropriate = 0.3
/// MOST performs Elite Level Appropriate = 0.5
/// If thresholds not met, returns 0.0
func runningDoD(teamSize: Int, passes: [RunningPass]) -> Double {
    guard let thresholds = UnitedTumblingRubric.row(forAthleteCount: teamSize) else {
        return 0.0
    }

    // Group passes by skill ID and find best participation for each skill
    let bestBySkill = Dictionary(grouping: passes) { $0.skillId }
        .compactMapValues { (group: [RunningPass]) -> RunningPass? in
            group.max { $0.participants < $1.participants }
        }

    // Find best skill where MOST performs Advanced or Elite
    let mostPasses = bestBySkill.values.filter { pass in
        pass.participants >= thresholds.most && pass.tier.isAdvancedOrElite
    }

    // Prefer Elite over Advanced for higher score
    if mostPasses.contains(where: { $0.tier == SkillTier.elite }) {
        return 0.5  // Elite Level Appropriate by MOST
    } else if mostPasses.contains(where: { $0.tier == SkillTier.advanced }) {
        return 0.3  // Advanced Level Appropriate by MOST
    }

    return 0.0  // No threshold met
}

/// Calculate running tumbling max participation (0-0.5)
/// MAX performs Level skill = 0.3
/// MAX performs Advanced Level Appropriate = 0.5
func runningMaxParticipation(teamSize: Int, passes: [RunningPass]) -> Double {
    guard let thresholds = UnitedTumblingRubric.row(forAthleteCount: teamSize) else {
        return 0.0
    }

    // Group passes by skill ID and find best participation for each skill
    let bestBySkill = Dictionary(grouping: passes) { $0.skillId }
        .compactMapValues { (group: [RunningPass]) -> RunningPass? in
            group.max { $0.participants < $1.participants }
        }

    // Find skills where MAX performs them
    let maxPasses = bestBySkill.values.filter { pass in
        pass.participants >= thresholds.max
    }

    // Prefer Advanced/Elite over Level for higher score
    if maxPasses.contains(where: { $0.tier == SkillTier.advanced || $0.tier == SkillTier.elite }) {
        return 0.5  // Advanced Level Appropriate by MAX (Elite also qualifies)
    } else if maxPasses.contains(where: { $0.tier == SkillTier.level }) {
        return 0.3  // Level skill by MAX
    }

    return 0.0  // No threshold met
}

/// Complete running tumbling scoring result
struct RunningTumblingResult {
    let difficulty: DifficultyScore
    let degreeOfDifficulty: Double
    let maxParticipation: Double
    let maxDegreeOfDifficulty: Double = 0.5
    let maxMaxParticipation: Double = 0.5

    var categoryScore: CategoryScore {
        CategoryScore(
            difficulty: difficulty.rawValue,
            degreeOfDifficulty: degreeOfDifficulty,
            maxParticipationBonus: maxParticipation,
            maxDifficulty: ScoringConstants.maxRunningDifficulty,
            maxDegreeOfDifficulty: maxDegreeOfDifficulty,
            maxParticipationBonusPossible: maxMaxParticipation
        )
    }
}

/// Calculate complete running tumbling score
public func calculateRunningTumblingScore(passes: [RunningPass], teamSize: Int) -> CategoryScore {
    // Find maximum participant count among level appropriate skills
    let levelAppropriatePasses = passes.filter { $0.isLevelAppropriate }
    let maxLevelAppropriateParticipants = levelAppropriatePasses.map { $0.participants }.max() ?? 0

    let difficultyScore = StandingTumblingCalculations.standingTumblingDifficulty(
        teamSize: teamSize,
        maxLevelAppropriateParticipants: maxLevelAppropriateParticipants
    )
    let degreeOfDifficulty = runningDoD(teamSize: teamSize, passes: passes)
    let maxParticipation = runningMaxParticipation(teamSize: teamSize, passes: passes)

    let result = RunningTumblingResult(
        difficulty: difficultyScore,
        degreeOfDifficulty: degreeOfDifficulty,
        maxParticipation: maxParticipation
    )

    #if DEBUG
        if let thresholds = UnitedTumblingRubric.row(forAthleteCount: teamSize) {
            print("🏃 RUNNING TUMBLING DEBUG:")
            print("  Team Size: \(teamSize)")
            print(
                "  Thresholds - Majority: \(thresholds.majority), Most: \(thresholds.most), Max: \(thresholds.max)"
            )
            print("  Total Passes: \(passes.count)")
            print("  Max Level Appropriate Participants: \(maxLevelAppropriateParticipants)")
            for pass in passes.prefix(5) {
                print(
                    "    - \(pass.skillName): \(pass.participants) athletes, tier: \(pass.tier), level: \(pass.isLevelAppropriate)"
                )
            }
            print("  Difficulty Score: \(difficultyScore.rawValue)")
            print("  Degree of Difficulty: \(degreeOfDifficulty)")
            print("  Max Participation: \(maxParticipation)")
        }
    #endif

    return result.categoryScore
}
