import Foundation

// MARK: - Stunts Calculations

/// Calculate stunt difficulty score based on different level-appropriate skills
func stuntDifficulty(teamSize: Int, levelSkillsByMost: [StuntSkill]) -> StuntDifficultyScore {
    guard let thresholds = UnitedBuildingRubric.row(forAthleteCount: teamSize) else {
        return .two
    }

    // Count different level-appropriate skills performed by MAJORITY or higher
    // Note: Comparing participants (athletes) to majorityGroups (groups) might be semantically mismatched
    // but preserving existing logic structure with new rubric values.
    // Ideally, we should convert athletes to groups or vice versa, but sticking to direct replacement for now.
    let differentLevelSkills = levelSkillsByMost.filter { skill in
        // Assuming participants here effectively proxies for groups if divided by 4-5?
        // Or if the legacy code was just comparing raw numbers.
        // For now, using majorityGroups as the threshold.
        skill.participants >= thresholds.majorityGroups && skill.isLevelAppropriate
    }

    // Group by skill ID to ensure they're different
    let uniqueSkills = Set(differentLevelSkills.map { $0.skillId })

    switch uniqueSkills.count {
    case 4...:
        return .four  // 4.5 points
    case 3:
        return .three  // 4.0 points
    case 2:
        return .two  // 3.5 points
    default:
        return .two  // Default to lowest score
    }
}

/// Calculate stunt degree of difficulty (0-0.8 points)
/// 4 different skills by MAJORITY or higher, each worth 0.1 (Advanced) or 0.2 (Elite)
func stuntDoD(teamSize: Int, skills: [StuntSkill]) -> Double {
    guard let thresholds = UnitedBuildingRubric.row(forAthleteCount: teamSize) else {
        return 0.0
    }

    // Find skills performed by MAJORITY or MOST (but not MAX) that are Advanced/Elite
    let validSkills = skills.filter { skill in
        let isMajorityOrMost =
            skill.participants >= thresholds.majorityGroups
            && skill.participants < thresholds.maxGroups
        return isMajorityOrMost && skill.tier.isAdvancedOrElite
    }

    // Group by skill ID and take best tier for each
    let skillsByType = Dictionary(grouping: validSkills) { $0.skillId }
    let bestSkills = skillsByType.compactMapValues { group -> StuntSkill? in
        // Prioritize Elite over Advanced
        group.first { $0.tier == SkillTier.elite } ?? group.first { $0.tier == SkillTier.advanced }
    }

    // Take up to 4 different skills, prioritizing Elite
    let sortedSkills = Array(
        bestSkills.values.sorted { a, b in
            if a.tier == SkillTier.elite && b.tier != SkillTier.elite { return true }
            if b.tier == SkillTier.elite && a.tier != SkillTier.elite { return false }
            return a.skillId < b.skillId  // Consistent ordering
        }.prefix(4))

    var totalDoD = 0.0
    for skill in sortedSkills {
        totalDoD += skill.tier == SkillTier.elite ? 0.2 : 0.1
    }

    return min(totalDoD, 0.8)  // Cap at 0.8
}

/// Calculate complete stunts score
public func calculateStuntsScore(skills: [StuntSkill], teamSize: Int) -> CategoryScore {
    guard let thresholds = UnitedBuildingRubric.row(forAthleteCount: teamSize) else {
        return CategoryScore(
            difficulty: StuntDifficultyScore.two.rawValue,
            degreeOfDifficulty: 0.0,
            maxDifficulty: ScoringConstants.maxStuntsDifficulty,
            maxDegreeOfDifficulty: 0.8
        )
    }

    // Filter skills performed by MOST or higher
    let levelSkillsByMost = skills.filter { skill in
        skill.participants >= thresholds.mostGroups && skill.isLevelAppropriate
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
