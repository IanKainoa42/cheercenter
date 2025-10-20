import Foundation

// MARK: - Stunts Calculations

/// Calculate stunt difficulty score based on different level-appropriate skills
func stuntDifficulty(teamSize: Int, levelSkillsByMost: [StuntSkill]) -> StuntDifficultyScore {
    let thresholds = ScoringRules.buildingQuantityThresholds(teamSize: teamSize)
    
    // Count different level-appropriate skills performed by MAJORITY or higher
    let differentLevelSkills = levelSkillsByMost.filter { skill in
        skill.participants >= thresholds.majority && skill.isLevelAppropriate
    }
    
    // Group by skill ID to ensure they're different
    let uniqueSkills = Set(differentLevelSkills.map { $0.skillId })
    
    switch uniqueSkills.count {
    case 4...:
        return .four  // 4.5 points
    case 3:
        return .three // 4.0 points
    case 2:
        return .two   // 3.5 points
    default:
        return .two   // Default to lowest score
    }
}

/// Calculate stunt degree of difficulty (0-0.8 points)
/// 4 different skills by MAJORITY or higher, each worth 0.1 (Advanced) or 0.2 (Elite)
func stuntDoD(teamSize: Int, skills: [StuntSkill]) -> Double {
    let thresholds = ScoringRules.buildingQuantityThresholds(teamSize: teamSize)
    
    // Find skills performed by MAJORITY or MOST (but not MAX) that are Advanced/Elite
    let validSkills = skills.filter { skill in
        let isMajorityOrMost = skill.participants >= thresholds.majority && skill.participants < thresholds.max
        return isMajorityOrMost && skill.tier.isAdvancedOrElite
    }
    
    // Group by skill ID and take best tier for each
    let skillsByType = Dictionary(grouping: validSkills, by: { $0.skillId })
    let bestSkills = skillsByType.compactMapValues { group -> StuntSkill? in
        // Prioritize Elite over Advanced
        group.first { $0.tier == .elite } ?? group.first { $0.tier == .advanced }
    }
    
    // Take up to 4 different skills, prioritizing Elite
    let sortedSkills = Array(bestSkills.values.sorted { a, b in
        if a.tier == .elite && b.tier != .elite { return true }
        if b.tier == .elite && a.tier != .elite { return false }
        return a.skillId < b.skillId // Consistent ordering
    }.prefix(4))
    
    var totalDoD = 0.0
    for skill in sortedSkills {
        totalDoD += skill.tier == .elite ? 0.2 : 0.1
    }
    
    return min(totalDoD, 0.8) // Cap at 0.8
}

/// Calculate complete stunts score
public func calculateStuntsScore(skills: [StuntSkill], teamSize: Int) -> CategoryScore {
    let thresholds = ScoringRules.buildingQuantityThresholds(teamSize: teamSize)
    
    // Filter skills performed by MOST or higher
    let levelSkillsByMost = skills.filter { skill in
        skill.participants >= thresholds.most && skill.isLevelAppropriate
    }
    
    let difficultyScore = stuntDifficulty(teamSize: teamSize, levelSkillsByMost: levelSkillsByMost)
    let degreeOfDifficulty = stuntDoD(teamSize: teamSize, skills: skills)
    
    return CategoryScore(
        difficulty: difficultyScore.rawValue,
        degreeOfDifficulty: degreeOfDifficulty,
        maxDifficulty: ScoringConstants.maxStuntsDifficulty,
        maxDegreeOfDifficulty: 0.8
    )
}
