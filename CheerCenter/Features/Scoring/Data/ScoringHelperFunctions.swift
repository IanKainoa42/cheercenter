import Foundation

// MARK: - Helper Functions

/// Process skills with common filtering and mapping logic
func processSkills<T>(
    from skills: [SkillSnapshot],
    classifier: (String) -> Bool,
    createSkill: (SkillSnapshot) -> T
) -> [T] {
    skills
        .filter { !$0.name.isEmpty && classifier($0.name) }
        .map(createSkill)
}

/// Calculate max participation points for guidance generation
func calculateMaxParticipationPoints(currentDoD: Double) -> Double {
    switch currentDoD {
    case ...ScoringConstants.lowDoDThreshold: return ScoringConstants.lowDoDThreshold
    case ...ScoringConstants.mediumDoDThreshold: return ScoringConstants.mediumDoDThreshold
    case ...ScoringConstants.highDoDThreshold: return ScoringConstants.highDoDThreshold
    default: return ScoringConstants.highDoDThreshold
    }
}

/// Calculate remaining DoD points for guidance generation
func calculateRemainingDoD(currentDoD: Double) -> Double {
    let baseDoD = currentDoD > ScoringConstants.highDoDThreshold ? ScoringConstants.highDoDThreshold : currentDoD > ScoringConstants.mediumDoDThreshold ? ScoringConstants.mediumDoDThreshold : currentDoD > ScoringConstants.lowDoDThreshold ? ScoringConstants.lowDoDThreshold : 0
    return currentDoD - baseDoD
}

/// Determine skill tier from difficulty string
private func determineSkillTier(_ difficulty: String?) -> SkillTier {
    guard let difficulty = difficulty?.uppercased() else { return .level }
    
    if difficulty.contains("ELITE") {
        return .elite
    } else if difficulty.contains("ADVANCED") {
        return .advanced
    } else {
        return .level
    }
}
