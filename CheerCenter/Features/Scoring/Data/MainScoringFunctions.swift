import Foundation

// MARK: - Main Scoring Functions

/// Calculate complete routine score using pure functions
public func calculateRoutineScore(teamSnapshot: TeamSnapshot, classifier: SkillClassifier) -> RoutineScore {
    // Process skills into category-specific arrays
    let standingPasses = processSkills(
        from: teamSnapshot.skills,
        classifier: classifier.isStandingTumblingSkill
    ) { skill in
        StandingPass(
            skillId: skill.name,
            skillName: skill.name,
            tier: determineSkillTier(skill.difficulty),
            participants: skill.athleteCount,
            isLevelAppropriate: skill.difficulty?.contains(ScoringConstants.levelAppropriateString) == true
        )
    }
    
    let runningPasses = processSkills(
        from: teamSnapshot.skills,
        classifier: classifier.isRunningTumblingSkill
    ) { skill in
        RunningPass(
            skillId: skill.name,
            skillName: skill.name,
            tier: determineSkillTier(skill.difficulty),
            participants: skill.athleteCount,
            isLevelAppropriate: skill.difficulty?.contains(ScoringConstants.levelAppropriateString) == true
        )
    }
    
    let stuntSkills = processSkills(
        from: teamSnapshot.skills,
        classifier: classifier.isStuntSkill
    ) { skill in
        StuntSkill(
            skillId: skill.name,
            skillName: skill.name,
            tier: determineSkillTier(skill.difficulty),
            participants: skill.athleteCount,
            isLevelAppropriate: skill.difficulty?.contains(ScoringConstants.levelAppropriateString) == true
        )
    }
    
    let tossSkills = processSkills(
        from: teamSnapshot.skills,
        classifier: classifier.isTossSkill
    ) { skill in
        TossSkill(
            skillId: skill.name,
            skillName: skill.name,
            tier: determineSkillTier(skill.difficulty),
            participants: skill.athleteCount,
            isLevelAppropriate: skill.difficulty?.contains(ScoringConstants.levelAppropriateString) == true,
            sectionName: skill.sectionName ?? ScoringConstants.unknownSection
        )
    }
    
    let jumpSkills = processSkills(
        from: teamSnapshot.skills,
        classifier: classifier.isJumpSkill
    ) { skill in
        JumpSkill(
            skillId: skill.name,
            skillName: skill.name,
            tier: determineSkillTier(skill.difficulty),
            participants: skill.athleteCount,
            isLevelAppropriate: skill.difficulty?.contains(ScoringConstants.levelAppropriateString) == true
        )
    }
    
    let pyramidSkills = processSkills(
        from: teamSnapshot.skills,
        classifier: { skill in classifier.isPyramidSection(skill.sectionName) }
    ) { skill in
        PyramidSkill(
            skillId: skill.name,
            skillName: skill.name,
            tier: determineSkillTier(skill.difficulty),
            participants: skill.athleteCount,
            isLevelAppropriate: skill.difficulty?.contains(ScoringConstants.levelAppropriateString) == true
        )
    }
    
    // Calculate scores for each category
    let standingScore = calculateStandingTumblingScore(passes: standingPasses, teamSize: teamSnapshot.size)
    let runningScore = calculateRunningTumblingScore(passes: runningPasses, teamSize: teamSnapshot.size)
    let stuntsScore = calculateStuntsScore(skills: stuntSkills, teamSize: teamSnapshot.size)
    let tossesScore = calculateTossesScore(skills: tossSkills, teamSize: teamSnapshot.size)
    let jumpsScore = calculateJumpsScore(skills: jumpSkills, teamSize: teamSnapshot.size)
    let pyramidScore = calculatePyramidScore(skills: pyramidSkills, teamSize: teamSnapshot.size)
    
    return RoutineScore(
        standingTumbling: standingScore,
        runningTumbling: runningScore,
        stunts: stuntsScore,
        tosses: tossesScore,
        jumps: jumpsScore,
        pyramid: pyramidScore
    )
}
