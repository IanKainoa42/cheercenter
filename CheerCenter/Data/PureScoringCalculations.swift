import Foundation

// MARK: - Pure Scoring Calculations

/// Pure scoring calculation functions that operate on value types only.
/// These functions are thread-safe, testable, and have no dependencies on Core Data.

// MARK: - Input Data Models

/// Snapshot of skill data for pure calculations
struct SkillSnapshot: Sendable {
    let name: String
    let difficulty: String?
    let sectionName: String?
    let stuntGroupHasMembers: Bool
    let stuntGroupCount: Int
    let athleteCount: Int
}

/// Snapshot of team data for pure calculations
struct TeamSnapshot: Sendable {
    let size: Int
    let skills: [SkillSnapshot]
}

// MARK: - Skill Classification

/// Pure skill classification functions
struct SkillClassifier {
    let standingTumblingSkillNames: Set<String>
    let runningTumblingSkillNames: Set<String>
    let stuntSkillNames: Set<String>
    let tossSkillNames: Set<String>
    let jumpSkillKeywords: [String]
    
    init(standingTumbling: Set<String>, runningTumbling: Set<String>, 
         stunts: Set<String>, tosses: Set<String>, jumpKeywords: [String]) {
        self.standingTumblingSkillNames = standingTumbling
        self.runningTumblingSkillNames = runningTumbling
        self.stuntSkillNames = stunts
        self.tossSkillNames = tosses
        self.jumpSkillKeywords = jumpKeywords
    }
    
    func isStandingTumblingSkill(_ skillName: String) -> Bool {
        return standingTumblingSkillNames.contains(skillName.uppercased())
    }
    
    func isRunningTumblingSkill(_ skillName: String) -> Bool {
        return runningTumblingSkillNames.contains(skillName.uppercased())
    }
    
    func isStuntSkill(_ skillName: String) -> Bool {
        return stuntSkillNames.contains(skillName.uppercased())
    }
    
    func isTossSkill(_ skillName: String) -> Bool {
        return tossSkillNames.contains(skillName.uppercased())
    }
    
    func isJumpSkill(_ skillName: String) -> Bool {
        let upperSkillName = skillName.uppercased()
        return jumpSkillKeywords.contains { upperSkillName.contains($0) }
    }
    
    func isPyramidSection(_ sectionName: String?) -> Bool {
        guard let sectionName = sectionName else { return false }
        return sectionName.lowercased().contains("pyramid")
    }
}

// MARK: - Pure Scoring Functions

/// Calculate complete routine score using pure functions only
func calculateRoutineScore(teamSnapshot: TeamSnapshot, classifier: SkillClassifier) -> RoutineScore {
    let standingResult = calculateStandingTumblingScore(teamSnapshot: teamSnapshot, classifier: classifier)
    let runningResult = calculateRunningTumblingScore(teamSnapshot: teamSnapshot, classifier: classifier)
    let stuntsResult = calculateStuntsScore(teamSnapshot: teamSnapshot, classifier: classifier)
    let tossesResult = calculateTossesScore(teamSnapshot: teamSnapshot, classifier: classifier)
    let jumpsResult = calculateJumpsScore(teamSnapshot: teamSnapshot, classifier: classifier)
    let pyramidResult = calculatePyramidScore(teamSnapshot: teamSnapshot, classifier: classifier)
    
    return RoutineScore(
        standingTumbling: standingResult,
        runningTumbling: runningResult,
        stunts: stuntsResult,
        tosses: tossesResult,
        jumps: jumpsResult,
        pyramid: pyramidResult
    )
}

/// Calculate standing tumbling score
func calculateStandingTumblingScore(teamSnapshot: TeamSnapshot, classifier: SkillClassifier) -> CategoryScore {
    let teamSize = teamSnapshot.size
    
    // Extract standing tumbling skills
    var standingPasses: [StandingPass] = []
    var standingLevelCount = 0
    
    for skill in teamSnapshot.skills {
        guard !skill.name.isEmpty else { continue }
        if classifier.isStandingTumblingSkill(skill.name) {
            let tier = SkillTier.from(difficulty: skill.difficulty ?? "")
            let participants = skill.athleteCount
            if tier == .level { 
                standingLevelCount = max(standingLevelCount, participants) 
            }
            standingPasses.append(StandingPass(
                skillId: skill.name, 
                skillName: skill.name, 
                tier: tier, 
                participants: participants, 
                isLevelAppropriate: tier == .level
            ))
        }
    }
    
    let result = scoreStandingTumbling(teamSize: teamSize, countAttemptingLevelPass: standingLevelCount, passes: standingPasses)
    return result.categoryScore
}

/// Calculate running tumbling score
func calculateRunningTumblingScore(teamSnapshot: TeamSnapshot, classifier: SkillClassifier) -> CategoryScore {
    let teamSize = teamSnapshot.size
    
    // Extract running tumbling skills
    var runningPasses: [RunningPass] = []
    var runningLevelCount = 0
    
    for skill in teamSnapshot.skills {
        if classifier.isRunningTumblingSkill(skill.name) {
            let tier = SkillTier.from(difficulty: skill.difficulty ?? "")
            let participants = skill.athleteCount
            if tier == .level { 
                runningLevelCount = max(runningLevelCount, participants) 
            }
            runningPasses.append(RunningPass(
                skillId: skill.name, 
                skillName: skill.name, 
                tier: tier, 
                participants: participants, 
                isLevelAppropriate: tier == .level
            ))
        }
    }
    
    let result = scoreRunningTumbling(teamSize: teamSize, countAttemptingLevelPass: runningLevelCount, passes: runningPasses)
    return result.categoryScore
}

/// Calculate stunts score
func calculateStuntsScore(teamSnapshot: TeamSnapshot, classifier: SkillClassifier) -> CategoryScore {
    let teamSize = teamSnapshot.size
    
    // Extract stunt skills
    var stuntSkills: [StuntSkill] = []
    
    for skill in teamSnapshot.skills {
        if classifier.isStuntSkill(skill.name) {
            let tier = SkillTier.from(difficulty: skill.difficulty ?? "")
            // For stunt groups: 1 stunt group = 1 skill instance (regardless of group size)
            // For individual skills: 1 athlete = 1 skill instance
            let participants = skill.stuntGroupHasMembers ? 1 : skill.athleteCount
            stuntSkills.append(StuntSkill(
                skillId: skill.name, 
                skillName: skill.name, 
                tier: tier, 
                participants: participants, 
                isLevelAppropriate: tier == .level
            ))
        }
    }
    
    let result = scoreStunts(teamSize: teamSize, skills: stuntSkills)
    return result.categoryScore
}

/// Calculate tosses score
func calculateTossesScore(teamSnapshot: TeamSnapshot, classifier: SkillClassifier) -> CategoryScore {
    let teamSize = teamSnapshot.size
    
    // Extract toss skills
    var tossSkills: [TossSkill] = []
    
    for skill in teamSnapshot.skills {
        if classifier.isTossSkill(skill.name) {
            let tier = SkillTier.from(difficulty: skill.difficulty ?? "")
            // For stunt groups: 1 stunt group = 1 skill instance (regardless of group size)
            // For individual skills: 1 athlete = 1 skill instance
            let participants = skill.stuntGroupHasMembers ? 1 : skill.athleteCount
            tossSkills.append(TossSkill(
                skillId: skill.name, 
                skillName: skill.name, 
                tier: tier, 
                participants: participants, 
                sectionId: skill.sectionName ?? "Unknown", 
                isLevelAppropriate: tier == .level
            ))
        }
    }
    
    return scoreTosses(teamSize: teamSize, tossSkills: tossSkills)
}

/// Calculate jumps score
func calculateJumpsScore(teamSnapshot: TeamSnapshot, classifier: SkillClassifier) -> CategoryScore {
    let teamSize = teamSnapshot.size
    
    // Extract jump skills
    var jumpSkills: [JumpSkill] = []
    
    for skill in teamSnapshot.skills {
        if classifier.isJumpSkill(skill.name) {
            let tier = SkillTier.from(difficulty: skill.difficulty ?? "")
            let participants = skill.athleteCount
            let isAdvanced = tier == .advanced || tier == .elite
            jumpSkills.append(JumpSkill(
                skillId: skill.name, 
                skillName: skill.name, 
                tier: tier, 
                participants: participants, 
                sectionId: skill.sectionName ?? "Unknown", 
                isAdvanced: isAdvanced, 
                isConnected: false, 
                connectionGroup: nil
            ))
        }
    }
    
    return scoreJumps(teamSize: teamSize, jumpSkills: jumpSkills)
}

/// Calculate pyramid score
func calculatePyramidScore(teamSnapshot: TeamSnapshot, classifier: SkillClassifier) -> CategoryScore {
    let teamSize = teamSnapshot.size
    
    // Extract pyramid skills
    var pyramidNames: [String] = []
    var levelPyramidCount = 0
    
    for skill in teamSnapshot.skills {
        if classifier.isPyramidSection(skill.sectionName) {
            pyramidNames.append(skill.name)
            if (skill.difficulty ?? "") == "Level Appropriate" { 
                levelPyramidCount += 1 
            }
        }
    }
    
    return scorePyramid(teamSize: teamSize, pyramidSkills: pyramidNames, levelAppropriateCount: levelPyramidCount)
}

// MARK: - Pure Guidance Generation

/// Generate scoring guidance using pure functions
func generateScoringGuidance(standingScore: CategoryScore, runningScore: CategoryScore, 
                           stuntsScore: CategoryScore, teamSize: Int) -> [ScoringGuidance] {
    var guidance: [ScoringGuidance] = []
    
    let thresholds = standingTumblingThresholds(teamSize: teamSize)
    let buildingThresholds = buildingQuantityThresholds(teamSize: teamSize)
    
    // Standing Tumbling Guidance
    if standingScore.difficulty < 3.0 {
        if standingScore.difficulty < 2.5 {
            guidance.append(ScoringGuidance(
                category: "Standing Tumbling",
                message: "Need \(thresholds.majority) athletes to perform level-appropriate standing tumbling to reach 2.5 difficulty",
                priority: .high
            ))
        }
        guidance.append(ScoringGuidance(
            category: "Standing Tumbling",
            message: "Need \(thresholds.most) athletes to perform level-appropriate standing tumbling to maximize at 3.0 difficulty",
            priority: .medium
        ))
    }
    
    if standingScore.degreeOfDifficulty < 1.0 {
        guidance.append(ScoringGuidance(
            category: "Standing Tumbling DoD",
            message: "Add different advanced/elite standing tumbling skills to maximize degree of difficulty (current: \(String(format: "%.1f", standingScore.degreeOfDifficulty))/1.0)",
            priority: .medium
        ))
    }
    
    if standingScore.percentage >= 90 {
        guidance.append(ScoringGuidance(
            category: "Standing Tumbling",
            message: "Excellent! Standing tumbling is nearly maximized (\(String(format: "%.1f", standingScore.percentage))%)",
            priority: .low
        ))
    }
    
    // Running Tumbling Guidance
    if runningScore.difficulty < 3.0 {
        if runningScore.difficulty < 2.5 {
            guidance.append(ScoringGuidance(
                category: "Running Tumbling",
                message: "Need \(thresholds.majority) athletes to perform level-appropriate running tumbling to reach 2.5 difficulty",
                priority: .high
            ))
        }
        guidance.append(ScoringGuidance(
            category: "Running Tumbling",
            message: "Need \(thresholds.most) athletes to perform level-appropriate running tumbling to maximize at 3.0 difficulty",
            priority: .medium
        ))
    }
    
    if runningScore.degreeOfDifficulty < 1.0 {
        let currentDoD = runningScore.degreeOfDifficulty
        if currentDoD < 0.5 {
            guidance.append(ScoringGuidance(
                category: "Running Tumbling DoD",
                message: "Add elite running tumbling skills performed by MOST (\(thresholds.most) athletes) for 0.5 DoD points",
                priority: .medium
            ))
        }
        if currentDoD < 0.3 {
            guidance.append(ScoringGuidance(
                category: "Running Tumbling DoD",
                message: "Add advanced running tumbling skills performed by MOST (\(thresholds.most) athletes) for 0.3 DoD points",
                priority: .medium
            ))
        }
        
        // Max Participation guidance
        guidance.append(ScoringGuidance(
            category: "Running Tumbling Max",
            message: "Get MAX participation (\(thresholds.max) athletes) in running tumbling for additional 0.3-0.5 points",
            priority: .medium
        ))
    }
    
    if runningScore.percentage >= 90 {
        guidance.append(ScoringGuidance(
            category: "Running Tumbling",
            message: "Excellent! Running tumbling is nearly maximized (\(String(format: "%.1f", runningScore.percentage))%)",
            priority: .low
        ))
    }
    
    // Stunts Guidance
    if stuntsScore.difficulty < 4.5 {
        if stuntsScore.difficulty < 4.0 {
            if stuntsScore.difficulty < 3.5 {
                guidance.append(ScoringGuidance(
                    category: "Stunts",
                    message: "Need MOST (\(buildingThresholds.most) groups) to perform 2 different level-appropriate stunt skills to reach 3.5 difficulty",
                    priority: .high
                ))
            } else {
                guidance.append(ScoringGuidance(
                    category: "Stunts",
                    message: "Need MOST (\(buildingThresholds.most) groups) to perform 3 different level-appropriate stunt skills to reach 4.0 difficulty",
                    priority: .high
                ))
            }
        } else {
            guidance.append(ScoringGuidance(
                category: "Stunts",
                message: "Need MOST (\(buildingThresholds.most) groups) to perform 4 different level-appropriate stunt skills to maximize at 4.5 difficulty",
                priority: .medium
            ))
        }
    }
    
    if stuntsScore.degreeOfDifficulty < 1.5 {
        let currentDoD = stuntsScore.degreeOfDifficulty
        guidance.append(ScoringGuidance(
            category: "Stunts DoD",
            message: "Add up to 4 different advanced/elite stunt skills performed by MOST for up to 0.8 DoD points (current: \(String(format: "%.1f", currentDoD - (currentDoD > 0.7 ? 0.7 : currentDoD > 0.5 ? 0.5 : currentDoD > 0.3 ? 0.3 : 0)))/0.8)",
            priority: .medium
        ))
        
        // Max Participation guidance for stunts
        let maxParticipationPoints = currentDoD > 0.7 ? 0.7 : currentDoD > 0.5 ? 0.5 : currentDoD > 0.3 ? 0.3 : 0
        if maxParticipationPoints < 0.7 {
            guidance.append(ScoringGuidance(
                category: "Stunts Max",
                message: "Get MAX participation (\(buildingThresholds.max) groups) in elite stunts for 0.7 points, or advanced stunts for 0.5 points",
                priority: .medium
            ))
        }
    }
    
    if stuntsScore.percentage >= 90 {
        guidance.append(ScoringGuidance(
            category: "Stunts",
            message: "Excellent! Stunts are nearly maximized (\(String(format: "%.1f", stuntsScore.percentage))%)",
            priority: .low
        ))
    }
    
    return guidance
}

// MARK: - Pyramid Skills Extraction

/// Extract pyramid skill names from team snapshot
func extractPyramidSkills(teamSnapshot: TeamSnapshot, classifier: SkillClassifier) -> [String] {
    return teamSnapshot.skills
        .filter { classifier.isPyramidSection($0.sectionName) }
        .map { $0.name }
        .sorted()
}
