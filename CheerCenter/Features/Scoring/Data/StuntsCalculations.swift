import Foundation

// MARK: - Stunts Calculations

/// Calculate stunt difficulty score based on different level-appropriate skills
func stuntDifficulty(teamSize: Int, levelSkillsByMost: [StuntSkill]) -> StuntDifficultyScore {
    guard let thresholds = UnitedBuildingRubric.row(forAthleteCount: teamSize) else {
        return .two
    }

    // Count different level-appropriate skills performed by MAJORITY or higher
    // Note: Participants now represents Group Count for Stunts
    let majorityGroups = thresholds.majorityGroups
    let differentLevelSkills = levelSkillsByMost.filter { skill in
        skill.participants >= majorityGroups && skill.isLevelAppropriate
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
/// Uses unioned athleteIDs for spillover logic when grouping by skillId
func stuntDoD(teamSize: Int, skills: [StuntSkill]) -> Double {
    guard let thresholds = UnitedBuildingRubric.row(forAthleteCount: teamSize) else {
        return 0.0
    }

    let majorityGroups = thresholds.majorityGroups

    // Group skills by skill ID and union athleteIDs for spillover logic
    let groupedBySkill = Dictionary(grouping: skills) { $0.skillId }
    
    // Find skills performed by MAJORITY or MOST (including MAX) that are Advanced/Elite
    // Use unioned athleteIDs count for threshold check, but ensure a single instance meets both criteria
    let validSkills = groupedBySkill.compactMap { (skillId, group) -> StuntSkill? in
        // Union athleteIDs from all instances of same skillId
        let unionedAthleteIDs = group.reduce(into: Set<String>()) { $0.formUnion($1.athleteIDs) }
        // For stunts, participants is group count, but we check threshold using group count
        // Find an instance that meets both tier and participation requirements
        let maxParticipants = group.map { $0.participants }.max() ?? 0
        let meetsThreshold = maxParticipants >= majorityGroups
        
        // Find best tier instance that also meets threshold
        if meetsThreshold {
            // Prioritize Elite over Advanced
            return group.first { $0.tier == SkillTier.elite && $0.tier.isAdvancedOrElite }
                ?? group.first { $0.tier == SkillTier.advanced && $0.tier.isAdvancedOrElite }
        }
        return nil
    }

    // Take up to 4 different skills, prioritizing Elite
    let sortedSkills = Array(
        validSkills.sorted { a, b in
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

/// Calculate stunt max participation bonus (0.0 - 0.7)
/// MAX performs Elite skill = 0.7
/// MOST performs Elite skill = 0.5
/// MAX performs Level skill = 0.3
/// Uses unioned athleteIDs for spillover logic when grouping by skillId
/// Ensures a single instance meets both tier and participation criteria
func stuntMaxParticipation(teamSize: Int, skills: [StuntSkill]) -> Double {
    guard let thresholds = UnitedBuildingRubric.row(forAthleteCount: teamSize) else {
        return 0.0
    }

    let maxGroups = thresholds.maxGroups
    let mostGroups = thresholds.mostGroups

    // Group skills by skill ID and union athleteIDs for spillover logic
    let groupedBySkill = Dictionary(grouping: skills) { $0.skillId }

    // Check for Elite skill by MAX (0.7)
    // Must find a SINGLE instance that meets both criteria: tier == .elite AND participants >= maxGroups
    let hasEliteMax = groupedBySkill.values.contains { group in
        group.contains { skill in
            skill.participants >= maxGroups && skill.tier == .elite
        }
    }
    if hasEliteMax { return 0.7 }

    // Check for Elite skill by MOST (0.5)
    // Must find a SINGLE instance that meets both criteria: tier == .elite AND participants >= mostGroups
    let hasEliteMost = groupedBySkill.values.contains { group in
        group.contains { skill in
            skill.participants >= mostGroups && skill.tier == .elite
        }
    }
    if hasEliteMost { return 0.5 }

    // Check for Level skill by MAX (0.3)
    // Must find a SINGLE instance that meets both criteria: isLevelAppropriate AND participants >= maxGroups
    let hasLevelMax = groupedBySkill.values.contains { group in
        group.contains { skill in
            skill.participants >= maxGroups && skill.isLevelAppropriate
        }
    }
    if hasLevelMax { return 0.3 }

    return 0.0
}

/// Calculate complete stunts score
public func calculateStuntsScore(skills: [StuntSkill], teamSize: Int) -> CategoryScore {
    guard let thresholds = UnitedBuildingRubric.row(forAthleteCount: teamSize) else {
        return CategoryScore(
            difficulty: StuntDifficultyScore.two.rawValue,
            degreeOfDifficulty: 0.0,
            maxParticipationBonus: 0.0,
            maxDifficulty: ScoringConstants.maxStuntsDifficulty,
            maxDegreeOfDifficulty: 0.8,
            maxParticipationBonusPossible: 0.7
        )
    }

    // Filter skills performed by MOST or higher
    // Note: skill.participants represents GROUP COUNT for stunts, not athlete count
    let mostGroups = thresholds.mostGroups
    let levelSkillsByMost = skills.filter { skill in
        skill.participants >= mostGroups && skill.isLevelAppropriate
    }

    let difficultyScore = stuntDifficulty(teamSize: teamSize, levelSkillsByMost: levelSkillsByMost)
    let degreeOfDifficulty = stuntDoD(teamSize: teamSize, skills: skills)
    let maxParticipation = stuntMaxParticipation(teamSize: teamSize, skills: skills)

    #if DEBUG
        print("🎯 STUNT SCORING DEBUG:")
        print("  Team Size: \(teamSize)")
        print("  Most Groups Threshold: \(mostGroups)")
        print("  Total Stunt Skills: \(skills.count)")
        print("  Level Skills by Most: \(levelSkillsByMost.count)")
        for skill in skills.prefix(5) {
            print("    - \(skill.skillName): \(skill.participants) groups, tier: \(skill.tier)")
        }
        print("  Difficulty Score: \(difficultyScore.rawValue)")
        print("  Degree of Difficulty: \(degreeOfDifficulty)")
        print("  Max Participation: \(maxParticipation)")
    #endif

    return CategoryScore(
        difficulty: difficultyScore.rawValue,
        degreeOfDifficulty: degreeOfDifficulty,
        maxParticipationBonus: maxParticipation,
        maxDifficulty: ScoringConstants.maxStuntsDifficulty,
        maxDegreeOfDifficulty: 0.8,
        maxParticipationBonusPossible: 0.7
    )
}
