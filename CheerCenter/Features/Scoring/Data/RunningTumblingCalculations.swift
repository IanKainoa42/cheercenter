import Foundation

// MARK: - Running Tumbling Calculations

/// Calculate running tumbling degree of difficulty (0-0.5)
func runningDoD(teamSize: Int, passes: [RunningPass]) -> Double {
    let thresholds = ScoringRules.standingTumblingThresholds(teamSize: teamSize)
    
    // Find best MOST participation for Advanced/Elite skills
    let mostPasses = passes.filter { pass in
        pass.participants >= thresholds.most && pass.tier.isAdvancedOrElite
    }
    
    if let _ = mostPasses.first(where: { $0.tier == SkillTier.elite }) {
        return 0.5  // Elite skill by MOST
    } else if mostPasses.contains(where: { $0.tier == SkillTier.advanced }) {
        return 0.3  // Advanced skill by MOST
    }
    
    return 0.0
}

/// Calculate running tumbling max participation (0-0.5)
func runningMaxParticipation(teamSize: Int, passes: [RunningPass]) -> Double {
    let thresholds = ScoringRules.standingTumblingThresholds(teamSize: teamSize)
    
    // Find best MAX participation
    let maxPasses = passes.filter { pass in
        pass.participants >= thresholds.max
    }
    
    if let _ = maxPasses.first(where: { $0.tier.isAdvancedOrElite }) {
        return 0.5  // Advanced/Elite skill by MAX
    } else if maxPasses.contains(where: { $0.tier == SkillTier.level }) {
        return 0.3  // Level skill by MAX
    }
    
    return 0.0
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
            degreeOfDifficulty: degreeOfDifficulty + maxParticipation,
            maxDifficulty: ScoringConstants.maxRunningDifficulty,
            maxDegreeOfDifficulty: maxDegreeOfDifficulty + maxMaxParticipation
        )
    }
}

/// Calculate complete running tumbling score
public func calculateRunningTumblingScore(passes: [RunningPass], teamSize: Int) -> CategoryScore {
    let countAttemptingLevelPass = passes.filter { $0.isLevelAppropriate }.count
    let difficultyScore = StandingTumblingCalculations.standingTumblingDifficulty(teamSize: teamSize, countAttemptingLevelPass: countAttemptingLevelPass)
    let degreeOfDifficulty = runningDoD(teamSize: teamSize, passes: passes)
    let maxParticipation = runningMaxParticipation(teamSize: teamSize, passes: passes)
    
    let result = RunningTumblingResult(
        difficulty: difficultyScore,
        degreeOfDifficulty: degreeOfDifficulty,
        maxParticipation: maxParticipation
    )
    
    return result.categoryScore
}
