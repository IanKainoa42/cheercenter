import Foundation

// MARK: - Pure Scoring Calculations

/// Pure scoring calculation functions that operate on value types only.
/// These functions are thread-safe, testable, and have no dependencies on Core Data.
///
/// This file has been refactored into smaller, focused modules:
/// - ScoringConstants.swift - Constants and thresholds
/// - ScoringModels.swift - Core data models
/// - ScoringDataModels.swift - Input/output data structures
/// - SkillClassifier.swift - Skill classification logic
/// - ScoringHelperFunctions.swift - Common utility functions
/// - MainScoringFunctions.swift - Main scoring orchestration
/// - StandingTumblingCalculations.swift - Standing tumbling scoring
/// - RunningTumblingCalculations.swift - Running tumbling scoring
/// - StuntsCalculations.swift - Stunts scoring
/// - TossesAndJumpsCalculations.swift - Tosses and jumps scoring
/// - PyramidCalculations.swift - Pyramid scoring

// MARK: - Public API

/// Calculate complete routine score using pure functions
/// This is the main entry point for scoring calculations
public func calculateRoutineScore(teamSnapshot: TeamSnapshot, classifier: SkillClassifier) -> RoutineScore {
    // Process skills into category-specific arrays
    let standingPasses = processSkills(
        from: teamSnapshot.skills,
        classifier: classifier.isStandingTumblingSkill
    ) { skill in
        StandingPass(
            skillId: skill.name,
            skillName: skill.name,
            tier: SkillTier.from(difficulty: skill.difficulty ?? ""),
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
            tier: SkillTier.from(difficulty: skill.difficulty ?? ""),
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
            tier: SkillTier.from(difficulty: skill.difficulty ?? ""),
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
            tier: SkillTier.from(difficulty: skill.difficulty ?? ""),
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
            tier: SkillTier.from(difficulty: skill.difficulty ?? ""),
            participants: skill.athleteCount,
            isLevelAppropriate: skill.difficulty?.contains(ScoringConstants.levelAppropriateString) == true
        )
    }
    
    let pyramidSkills = teamSnapshot.skills
        .filter { skill in classifier.isPyramidSection(skill.sectionName) }
        .map { skill in
            PyramidSkill(
                skillId: skill.name,
                skillName: skill.name,
                tier: SkillTier.from(difficulty: skill.difficulty ?? ""),
                participants: skill.athleteCount,
                isLevelAppropriate: skill.difficulty?.contains(ScoringConstants.levelAppropriateString) == true
            )
        }
    
    // Calculate scores for each category
    let standingScore = StandingTumblingCalculations.calculateStandingTumblingScore(passes: standingPasses, teamSize: teamSnapshot.size)
    let runningScore = calculateRunningTumblingScore(passes: runningPasses, teamSize: teamSnapshot.size)
    let stuntsScore = calculateStuntsScore(skills: stuntSkills, teamSize: teamSnapshot.size)
    let tossesScore = TossesAndJumpsCalculations.calculateTossesScore(skills: tossSkills, teamSize: teamSnapshot.size)
    let jumpsScore = TossesAndJumpsCalculations.calculateJumpsScore(skills: jumpSkills, teamSize: teamSnapshot.size)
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

/// Generate scoring guidance based on category scores
public func generateScoringGuidance(
    standingScore: CategoryScore,
    runningScore: CategoryScore,
    stuntsScore: CategoryScore,
    teamSize: Int
) -> [ScoringGuidance] {
    var guidance: [ScoringGuidance] = []
    
    // Standing Tumbling guidance
    if standingScore.percentage < 70.0 {
        guidance.append(ScoringGuidance(
            category: "Standing Tumbling",
            message: "Consider adding more standing tumbling skills or increasing difficulty",
            priority: .high
        ))
    } else if standingScore.percentage > 95.0 {
        guidance.append(ScoringGuidance(
            category: "Standing Tumbling",
            message: "Excellent standing tumbling coverage!",
            priority: .low
        ))
    }
    
    // Running Tumbling guidance
    if runningScore.percentage < 70.0 {
        guidance.append(ScoringGuidance(
            category: "Running Tumbling",
            message: "Add more running tumbling passes to maximize scoring potential",
            priority: .high
        ))
    }
    
    // Stunts guidance
    if stuntsScore.percentage < 70.0 {
        guidance.append(ScoringGuidance(
            category: "Stunts",
            message: "Focus on building stronger stunt sequences",
            priority: .medium
        ))
    }
    
    // Team size guidance
    if teamSize < 12 {
        guidance.append(ScoringGuidance(
            category: "Team Size",
            message: "Small team - focus on maximizing individual skill difficulty",
            priority: .medium
        ))
    }
    
    return guidance
}

/// Extract pyramid skills from team snapshot
public func extractPyramidSkills(teamSnapshot: TeamSnapshot, classifier: SkillClassifier) -> [String] {
    return teamSnapshot.skills.compactMap { skill in
        guard classifier.isPyramidSection(skill.sectionName) else { return nil }
        return skill.name
    }
}
