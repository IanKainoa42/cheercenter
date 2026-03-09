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

    // Filter for qualifying skills (Advanced or Elite for full credit, Level for partial)
    let advancedOrElitePasses = passes.filter { $0.tier.isAdvancedOrElite }
    let levelPasses = passes.filter { $0.tier == .level }

    // Calculate cumulative unique athletes for Advanced/Elite
    let advancedOrEliteAthletes = advancedOrElitePasses.reduce(into: Set<String>()) {
        $0.formUnion($1.athleteIDs)
    }

    // Calculate cumulative unique athletes for Level (including those who did Advanced/Elite if they also did Level,
    // but typically we just care about total coverage. If an athlete did Advanced, they count for Advanced.
    // If they ONLY did Level, they count for Level.)
    // However, usually simpler: Total unique athletes doing ANY relevant skill.

    let levelAthletes = levelPasses.reduce(into: Set<String>()) {
        $0.formUnion($1.athleteIDs)
    }

    // Check if Advanced/Elite coverage meets MAX threshold
    if advancedOrEliteAthletes.count >= thresholds.max {
        return 0.5  // Advanced/Elite by MAX
    }

    // Check if total coverage (Advanced/Elite + Level) meets MAX threshold
    // Typically, if you have 15 Elite and 9 Advanced, you get the 0.5.
    // If you have 15 Elite and 9 Level, do you get 0.3?
    // The "Bare Minimum" doc says "9 Advanced running skills... covers MP".
    // This implies they need to be Advanced to get the 0.5.

    // Logic:
    // If distinct athletes performing Advanced/Elite >= MAX -> 0.5
    // Else if distinct athletes performing ANY Level Appropriate skill >= MAX -> 0.3

    let allParticipatingAthletes = advancedOrEliteAthletes.union(levelAthletes)

    if allParticipatingAthletes.count >= thresholds.max {
        return 0.3  // Level skill by MAX (fallback)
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
    // Optimization: Using .lazy avoids allocating an intermediate array before calculating the max
    let maxLevelAppropriateParticipants = levelAppropriatePasses.lazy.map { $0.participants }.max() ?? 0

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

    return result.categoryScore
}
