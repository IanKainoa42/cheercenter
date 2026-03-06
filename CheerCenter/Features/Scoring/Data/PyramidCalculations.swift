import Foundation

// MARK: - Pyramid Difficulty Ranges

/// Pyramid difficulty ranges based on level-appropriate skill count
/// - Low range: 0-2 level-appropriate skills → 2.5-3.0 difficulty
/// - Mid range: 3 level-appropriate skills → 3.0-3.5 difficulty
/// - High range: 4+ level-appropriate skills → 3.6-4.0 difficulty
public enum PyramidDifficultyRange {
    case low    // 2.5-3.0
    case mid    // 3.0-3.5
    case high   // 3.6-4.0
    
    var minScore: Double {
        switch self {
        case .low: return 2.5
        case .mid: return 3.0
        case .high: return 3.6
        }
    }
    
    var maxScore: Double {
        switch self {
        case .low: return 3.0
        case .mid: return 3.5
        case .high: return 4.0
        }
    }
    
    static func range(forLevelAppropriateCount count: Int) -> PyramidDifficultyRange {
        if count >= 4 {
            return .high
        } else if count >= 3 {
            return .mid
        } else {
            return .low
        }
    }
}

// MARK: - Pyramid Calculations

/// Score pyramid difficulty based on total pyramid skills and level-appropriate count
/// Pyramid scoring uses difficulty ranges, not DoD or MP bonuses
func scorePyramid(teamSize: Int, pyramidSkills: [String], levelAppropriateCount: Int)
    -> CategoryScore {
    // Determine range based on level-appropriate skill count
    let range = PyramidDifficultyRange.range(forLevelAppropriateCount: levelAppropriateCount)
    
    // Interpolate within range based on total skill count (up to 30 skills for max)
    let clampedCount = min(max(pyramidSkills.count, 0), 30)
    let progress = Double(clampedCount) / 30.0
    let difficulty = range.minScore + (range.maxScore - range.minScore) * progress

    // Pyramid has NO DoD or MP bonuses - only difficulty score
    return CategoryScore(
        difficulty: difficulty,
        degreeOfDifficulty: 0.0,
        maxParticipationBonus: 0.0,
        maxDifficulty: 4.0,
        maxDegreeOfDifficulty: 0.0,
        maxParticipationBonusPossible: 0.0
    )
}

/// Calculate complete pyramid score
public func calculatePyramidScore(skills: [PyramidSkill], teamSize: Int) -> CategoryScore {
    let pyramidSkillNames = skills.map { $0.skillName }
    let levelAppropriateCount = skills.lazy.filter { $0.isLevelAppropriate }.count

    return scorePyramid(
        teamSize: teamSize, pyramidSkills: pyramidSkillNames,
        levelAppropriateCount: levelAppropriateCount)
}
