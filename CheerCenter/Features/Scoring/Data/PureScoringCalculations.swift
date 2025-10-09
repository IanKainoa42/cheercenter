import Foundation

// MARK: - Pure Scoring Calculations

/// Pure scoring calculation functions that operate on value types only.
/// These functions are thread-safe, testable, and have no dependencies on Core Data.

// MARK: - Constants

private enum ScoringConstants {
    static let maxStandingDifficulty = 3.0
    static let maxRunningDifficulty = 3.0
    static let maxStuntsDifficulty = 4.5
    static let levelAppropriateString = "Level Appropriate"
    static let unknownSection = "Unknown"
    
    // Performance thresholds
    static let lowPerformanceThreshold = 70.0
    static let highPerformanceThreshold = 90.0
    
    // Team size thresholds
    static let smallTeamThreshold = 12
    
    // DoD thresholds
    static let lowDoDThreshold = 0.3
    static let mediumDoDThreshold = 0.5
    static let highDoDThreshold = 0.7
}

// MARK: - Core Scoring Models

/// Represents the difficulty and degree of difficulty for a specific category
public struct CategoryScore: Sendable {
    let difficulty: Double
    let degreeOfDifficulty: Double
    let maxDifficulty: Double
    let maxDegreeOfDifficulty: Double
    
    var total: Double { difficulty + degreeOfDifficulty }
    var maxTotal: Double { maxDifficulty + maxDegreeOfDifficulty }
    var percentage: Double { maxTotal > 0 ? (total / maxTotal) * 100 : 0 }
    
    // Performance analysis properties
    var isMaximized: Bool { percentage >= 95.0 }
    var needsImprovement: Bool { percentage < 70.0 }
    
    var status: String {
        if isMaximized {
            return "Maximized"
        } else if needsImprovement {
            return "Needs Improvement"
        } else {
            return "Good"
        }
    }
}

/// Represents the complete scoring breakdown for a routine
public struct RoutineScore: Sendable {
    let standingTumbling: CategoryScore
    let runningTumbling: CategoryScore
    let stunts: CategoryScore
    let tosses: CategoryScore
    let jumps: CategoryScore
    let pyramid: CategoryScore
    
    var totalScore: Double {
        standingTumbling.total + runningTumbling.total + stunts.total + tosses.total + jumps.total + pyramid.total
    }
    
    var maxPossibleScore: Double {
        standingTumbling.maxTotal + runningTumbling.maxTotal + stunts.maxTotal + tosses.maxTotal + jumps.maxTotal + pyramid.maxTotal
    }
    
    var overallPercentage: Double {
        maxPossibleScore > 0 ? (totalScore / maxPossibleScore) * 100 : 0
    }
}

// MARK: - Skill Tier Enum
// Note: SkillTier is defined in ScoringRules.swift

// MARK: - Input Data Models

/// Snapshot of skill data for pure calculations
public struct SkillSnapshot: Sendable {
    let name: String
    let difficulty: String?
    let sectionName: String?
    let stuntGroupHasMembers: Bool
    let athleteCount: Int
}

/// Snapshot of team data for pure calculations
public struct TeamSnapshot: Sendable {
    let size: Int
    let skills: [SkillSnapshot]
}

// MARK: - Scoring Data Models

/// Standing tumbling pass with participation data
struct StandingPass {
    let skillId: String
    let skillName: String
    let tier: SkillTier
    let participants: Int
    let isLevelAppropriate: Bool
}

/// Running tumbling pass with participation data
struct RunningPass {
    let skillId: String
    let skillName: String
    let tier: SkillTier
    let participants: Int
    let isLevelAppropriate: Bool
}

/// Stunt skill with participation data
struct StuntSkill {
    let skillId: String
    let skillName: String
    let tier: SkillTier
    let participants: Int
    let isLevelAppropriate: Bool
}

/// Toss skill with participation and section data
struct TossSkill {
    let skillId: String
    let skillName: String
    let tier: SkillTier
    let participants: Int
    let sectionId: String
    let isLevelAppropriate: Bool
}

/// Jump skill with connection data
struct JumpSkill {
    let skillId: String
    let skillName: String
    let tier: SkillTier
    let participants: Int
    let sectionId: String
    let isAdvanced: Bool
    let isConnected: Bool  // Part of a connected sequence
    let connectionGroup: String?  // Identifier for connected sequence
}

/// Scoring guidance for coaching recommendations
public struct ScoringGuidance: Identifiable, Sendable {
    public let id = UUID()
    public let category: String
    public let message: String
    public let priority: Priority
    
    public enum Priority: String, CaseIterable, Sendable {
        case high = "High"
        case medium = "Medium"
        case low = "Low"
        
        public var color: String {
            switch self {
            case .high: return "red"
            case .medium: return "orange"
            case .low: return "green"
            }
        }
    }
}

// MARK: - Skill Classification

/// Pure skill classification functions
public struct SkillClassifier: Sendable {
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
        standingTumblingSkillNames.contains(skillName.uppercased())
    }
    
    func isRunningTumblingSkill(_ skillName: String) -> Bool {
        runningTumblingSkillNames.contains(skillName.uppercased())
    }
    
    func isStuntSkill(_ skillName: String) -> Bool {
        stuntSkillNames.contains(skillName.uppercased())
    }
    
    func isTossSkill(_ skillName: String) -> Bool {
        tossSkillNames.contains(skillName.uppercased())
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

// MARK: - Helper Functions

/// Process skills with common filtering and mapping logic
func processSkills<T>(
    from skills: [SkillSnapshot],
    classifier: (String) -> Bool,
    createSkill: (SkillSnapshot) -> T
) -> [T] {
    return skills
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
            sectionId: skill.sectionName ?? ScoringConstants.unknownSection,
            isLevelAppropriate: skill.difficulty?.contains(ScoringConstants.levelAppropriateString) == true
        )
    }
    
    // Precompute jump counts per section to infer connections efficiently
    let jumpSectionCounts: [String: Int] = {
        var counts: [String: Int] = [:]
        for s in teamSnapshot.skills where classifier.isJumpSkill(s.name) {
            let key = s.sectionName ?? ScoringConstants.unknownSection
            counts[key, default: 0] += 1
        }
        return counts
    }()
    
    let jumpSkills: [JumpSkill] = processSkills(
        from: teamSnapshot.skills,
        classifier: classifier.isJumpSkill
    ) { skill in
        let sectionId = skill.sectionName ?? ScoringConstants.unknownSection
        // Consider jumps within the same section as connected if there are 2+ in that section
        let connected = (jumpSectionCounts[sectionId] ?? 0) >= 2
        return JumpSkill(
            skillId: skill.name,
            skillName: skill.name,
            tier: determineSkillTier(skill.difficulty),
            participants: skill.athleteCount,
            sectionId: sectionId,
            isAdvanced: determineSkillTier(skill.difficulty).isAdvancedOrElite,
            isConnected: connected,
            connectionGroup: connected ? sectionId : nil
        )
    }
    
    // Calculate scores for each category
    let standingTumblingResult = scoreStandingTumbling(
        teamSize: teamSnapshot.size,
        countAttemptingLevelPass: standingPasses.filter { $0.isLevelAppropriate }.count,
        passes: standingPasses
    )
    
    let runningTumblingResult = scoreRunningTumbling(
        teamSize: teamSnapshot.size,
        countAttemptingLevelPass: runningPasses.filter { $0.isLevelAppropriate }.count,
        passes: runningPasses
    )
    
    let stuntsResult = scoreStunts(teamSize: teamSnapshot.size, skills: stuntSkills)
    let tossesScore = scoreTosses(teamSize: teamSnapshot.size, tossSkills: tossSkills)
    let jumpsScore = scoreJumps(teamSize: teamSnapshot.size, jumpSkills: jumpSkills)
    
    // Calculate pyramid score
    let pyramidSkills = extractPyramidSkills(teamSnapshot: teamSnapshot, classifier: classifier)
    let levelAppropriatePyramidCount = pyramidSkills.count // Simplified for now
    let pyramidScore = scorePyramid(
        teamSize: teamSnapshot.size,
        pyramidSkills: pyramidSkills,
        levelAppropriateCount: levelAppropriatePyramidCount
    )
    
    return RoutineScore(
        standingTumbling: standingTumblingResult.categoryScore,
        runningTumbling: runningTumblingResult.categoryScore,
        stunts: stuntsResult.categoryScore,
        tosses: tossesScore,
        jumps: jumpsScore,
        pyramid: pyramidScore
    )
}

/// Generate scoring guidance based on current scores
public func generateScoringGuidance(
    standingScore: CategoryScore,
    runningScore: CategoryScore,
    stuntsScore: CategoryScore,
    teamSize: Int
) -> [ScoringGuidance] {
    var guidance: [ScoringGuidance] = []
    
    // Standing Tumbling guidance
    if standingScore.percentage < ScoringConstants.lowPerformanceThreshold {
        guidance.append(ScoringGuidance(
            category: "Standing Tumbling",
            message: "Focus on increasing standing tumbling participation and difficulty",
            priority: .high
        ))
    } else if standingScore.percentage < ScoringConstants.highPerformanceThreshold {
        guidance.append(ScoringGuidance(
            category: "Standing Tumbling",
            message: "Good standing tumbling foundation, consider adding more advanced skills",
            priority: .medium
        ))
    }
    
    // Running Tumbling guidance
    if runningScore.percentage < ScoringConstants.lowPerformanceThreshold {
        guidance.append(ScoringGuidance(
            category: "Running Tumbling",
            message: "Work on running tumbling passes and participation",
            priority: .high
        ))
    } else if runningScore.percentage < ScoringConstants.highPerformanceThreshold {
        guidance.append(ScoringGuidance(
            category: "Running Tumbling",
            message: "Solid running tumbling, consider advanced connections",
            priority: .medium
        ))
    }
    
    // Stunts guidance
    if stuntsScore.percentage < ScoringConstants.lowPerformanceThreshold {
        guidance.append(ScoringGuidance(
            category: "Stunts",
            message: "Focus on stunt variety and level-appropriate skills",
            priority: .high
        ))
    } else if stuntsScore.percentage < ScoringConstants.highPerformanceThreshold {
        guidance.append(ScoringGuidance(
            category: "Stunts",
            message: "Good stunt variety, consider adding elite-level skills",
            priority: .medium
        ))
    }
    
    // Team size specific guidance
    if teamSize < ScoringConstants.smallTeamThreshold {
        guidance.append(ScoringGuidance(
            category: "Team Size",
            message: "Small team size may limit participation scoring opportunities",
            priority: .low
        ))
    }
    
    return guidance
}

/// Extract pyramid skills from team snapshot
public func extractPyramidSkills(teamSnapshot: TeamSnapshot, classifier: SkillClassifier) -> [String] {
    return teamSnapshot.skills
        .filter { skill in
            classifier.isPyramidSection(skill.sectionName) && !skill.name.isEmpty
        }
        .map { $0.name }
}

// MARK: - Helper Functions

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

// MARK: - Scoring Implementation Functions

// MARK: - Standing Tumbling Calculations

/// Calculate standing tumbling difficulty score
func standingTumblingDifficulty(teamSize: Int, countAttemptingLevelPass: Int) -> DifficultyScore {
    let thresholds = standingTumblingThresholds(teamSize: teamSize)
    
    if countAttemptingLevelPass >= thresholds.most {
        return .high  // 3.0
    } else if countAttemptingLevelPass >= thresholds.majority {
        return .mid   // 2.5
    } else {
        return .base  // 1.5
    }
}

/// Determine participation band for given count
func participationBand(for participants: Int, thresholds: TumblingQuantity) -> ParticipationBand? {
    if participants >= thresholds.max { return .max }
    if participants >= thresholds.most { return .most }
    if participants >= thresholds.majority { return .majority }
    return nil
}

/// Calculate standing tumbling degree of difficulty
func standingDoD(teamSize: Int, passes: [StandingPass]) -> Double {
    let thresholds = standingTumblingThresholds(teamSize: teamSize)
    
    // Group passes by skill ID and find best participation for each
    let bestBySkill = Dictionary(grouping: passes, by: { $0.skillId })
        .compactMapValues { group -> StandingPass? in
            group.max { a, b in
                let bandA = participationBand(for: a.participants, thresholds: thresholds)
                let bandB = participationBand(for: b.participants, thresholds: thresholds)
                
                func bandRank(_ band: ParticipationBand?) -> Int {
                    switch band {
                    case .max: return 3
                    case .most: return 2
                    case .majority: return 1
                    case .none: return 0
                    }
                }
                
                return bandRank(bandA) < bandRank(bandB)
            }
        }
    
    var totalDoD = 0.0
    
    // Check majority passes
    let majorityPasses = bestBySkill.values.filter { pass in
        guard let band = participationBand(for: pass.participants, thresholds: thresholds) else { return false }
        return band == .majority
    }
    
    var majorityPoints = 0.0
    for pass in majorityPasses {
        let key = DoDBandKey(passNumber: 1, tier: pass.tier, band: .majority)
        if let points = standingDoDPoints[key] {
            majorityPoints = max(majorityPoints, points)
        }
    }
    
    // Check most passes
    let mostPasses = bestBySkill.values.filter { pass in
        guard let band = participationBand(for: pass.participants, thresholds: thresholds) else { return false }
        return band == .most
    }
    
    var mostPoints = 0.0
    for pass in mostPasses {
        let key = DoDBandKey(passNumber: 2, tier: pass.tier, band: .most)
        if let points = standingDoDPoints[key] {
            mostPoints = max(mostPoints, points)
        }
    }
    
            // Take the best pass (prioritize most over majority)
            totalDoD = max(majorityPoints, mostPoints)
    
    return min(totalDoD, 1.0)
}

/// Complete standing tumbling scoring result
struct StandingTumblingResult {
    let difficulty: DifficultyScore
    let degreeOfDifficulty: Double
    let maxDegreeOfDifficulty: Double = 1.0
    
    var categoryScore: CategoryScore {
        CategoryScore(
            difficulty: difficulty.rawValue,
            degreeOfDifficulty: degreeOfDifficulty,
            maxDifficulty: 3.0,
            maxDegreeOfDifficulty: maxDegreeOfDifficulty
        )
    }
}

/// Score standing tumbling for a routine
func scoreStandingTumbling(teamSize: Int, countAttemptingLevelPass: Int, passes: [StandingPass]) -> StandingTumblingResult {
    let difficulty = standingTumblingDifficulty(teamSize: teamSize, countAttemptingLevelPass: countAttemptingLevelPass)
    let dod = standingDoD(teamSize: teamSize, passes: passes)
    
    return StandingTumblingResult(difficulty: difficulty, degreeOfDifficulty: dod)
}

// MARK: - Running Tumbling Calculations

/// Calculate running tumbling degree of difficulty (0-0.5)
func runningDoD(teamSize: Int, passes: [RunningPass]) -> Double {
    let thresholds = standingTumblingThresholds(teamSize: teamSize)
    
    // Find best MOST participation for Advanced/Elite skills
    let mostPasses = passes.filter { pass in
        pass.participants >= thresholds.most && pass.tier.isAdvancedOrElite
    }
    
    if let _ = mostPasses.first(where: { $0.tier == .elite }) {
        return 0.5  // Elite skill by MOST
    } else if mostPasses.contains(where: { $0.tier == .advanced }) {
        return 0.3  // Advanced skill by MOST
    }
    
    return 0.0
}

/// Calculate running tumbling max participation (0-0.5)
func runningMaxParticipation(teamSize: Int, passes: [RunningPass]) -> Double {
    let thresholds = standingTumblingThresholds(teamSize: teamSize)
    
    // Find best MAX participation
    let maxPasses = passes.filter { pass in
        pass.participants >= thresholds.max
    }
    
    if let _ = maxPasses.first(where: { $0.tier.isAdvancedOrElite }) {
        return 0.5  // Advanced/Elite skill by MAX
    } else if maxPasses.contains(where: { $0.tier == .level }) {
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
            maxDifficulty: 3.0,
            maxDegreeOfDifficulty: maxDegreeOfDifficulty + maxMaxParticipation
        )
    }
}

/// Score running tumbling for a routine
func scoreRunningTumbling(teamSize: Int, countAttemptingLevelPass: Int, passes: [RunningPass]) -> RunningTumblingResult {
    let difficulty = standingTumblingDifficulty(teamSize: teamSize, countAttemptingLevelPass: countAttemptingLevelPass)
    let dod = runningDoD(teamSize: teamSize, passes: passes)
    let maxParticipation = runningMaxParticipation(teamSize: teamSize, passes: passes)
    
    return RunningTumblingResult(
        difficulty: difficulty, 
        degreeOfDifficulty: dod, 
        maxParticipation: maxParticipation
    )
}

// MARK: - Stunts Calculations

/// Calculate stunt difficulty score based on different level-appropriate skills
func stuntDifficulty(teamSize: Int, levelSkillsByMost: [StuntSkill]) -> StuntDifficultyScore {
    let thresholds = buildingQuantityThresholds(teamSize: teamSize)
    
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
    let thresholds = buildingQuantityThresholds(teamSize: teamSize)
    
    // Find skills performed by MAJORITY or MOST (but not MAX) that are Advanced/Elite
    let validSkills = skills.filter { skill in
        let isMajorityOrMost = skill.participants >= thresholds.majority && skill.participants < thresholds.max
        return isMajorityOrMost && skill.tier.isAdvancedOrElite
    }
    
    // Group by skill ID and take best tier for each
    let skillsByType = Dictionary(grouping: validSkills, by: { $0.skillId })
    let bestSkills = skillsByType.compactMapValues { group -> StuntSkill? in
        // Prioritize Elite over Advanced
        return group.first { $0.tier == .elite } ?? group.first { $0.tier == .advanced }
    }
    
    // Take up to 4 different skills, prioritizing Elite
    let sortedSkills = Array(bestSkills.values.sorted { a, b in
        if a.tier == .elite && b.tier != .elite { return true }
        if b.tier == .elite && a.tier != .elite { return false }
        return a.skillId < b.skillId // Consistent ordering
    }.prefix(4))
    
    var totalDoD = 0.0
    for skill in sortedSkills {
        switch skill.tier {
        case .elite:
            totalDoD += 0.2
        case .advanced:
            totalDoD += 0.1
        case .level:
            break // Level skills don't count for DoD
        }
    }
    
    return min(totalDoD, 0.8)
}

/// Calculate stunt max participation (0-0.7 points)
func stuntMaxParticipation(teamSize: Int, skills: [StuntSkill]) -> Double {
    let thresholds = buildingQuantityThresholds(teamSize: teamSize)
    
    // Check for Elite skill by MAX (0.7 points)
    let eliteByMax = skills.filter { skill in
        skill.participants >= thresholds.max && skill.tier == .elite
    }
    if !eliteByMax.isEmpty {
        return 0.7
    }
    
    // Check for Advanced skill by MAX OR Elite skill by MOST (0.5 points)
    let advancedByMax = skills.filter { skill in
        skill.participants >= thresholds.max && skill.tier == .advanced
    }
    let eliteByMost = skills.filter { skill in
        skill.participants >= thresholds.most && skill.tier == .elite
    }
    if !advancedByMax.isEmpty || !eliteByMost.isEmpty {
        return 0.5
    }
    
    // Check for Level skill by MAX OR Advanced skill by MOST (0.3 points)
    let levelByMax = skills.filter { skill in
        skill.participants >= thresholds.max && skill.tier == .level
    }
    let advancedByMost = skills.filter { skill in
        skill.participants >= thresholds.most && skill.tier == .advanced
    }
    if !levelByMax.isEmpty || !advancedByMost.isEmpty {
        return 0.3
    }
    
    return 0.0
}

/// Complete stunts scoring result
struct StuntsResult {
    let difficulty: StuntDifficultyScore
    let degreeOfDifficulty: Double
    let maxParticipation: Double
    let maxDegreeOfDifficulty: Double = 0.8
    let maxMaxParticipation: Double = 0.7
    
    var categoryScore: CategoryScore {
        CategoryScore(
            difficulty: difficulty.rawValue,
            degreeOfDifficulty: round((degreeOfDifficulty + maxParticipation) * 100) / 100,
            maxDifficulty: 4.5,
            maxDegreeOfDifficulty: round((maxDegreeOfDifficulty + maxMaxParticipation) * 100) / 100
        )
    }
}

/// Score stunts for a routine
func scoreStunts(teamSize: Int, skills: [StuntSkill]) -> StuntsResult {
    let difficulty = stuntDifficulty(teamSize: teamSize, levelSkillsByMost: skills)
    let dod = stuntDoD(teamSize: teamSize, skills: skills)
    let maxParticipation = stuntMaxParticipation(teamSize: teamSize, skills: skills)
    
    return StuntsResult(
        difficulty: difficulty,
        degreeOfDifficulty: dod,
        maxParticipation: maxParticipation
    )
}

// MARK: - Tosses Calculations

/// Calculate toss difficulty score
func tossDifficulty(teamSize: Int, tossSkills: [TossSkill]) -> TossDifficultyScore {
    
    // Check for level-appropriate tosses
    let levelTosses = tossSkills.filter { toss in
        toss.isLevelAppropriate
    }
    
    if levelTosses.isEmpty {
        return .none
    }
    
    // Check if level tosses are performed in same section
    let tossesBySection = Dictionary(grouping: levelTosses, by: { $0.sectionId })
    
    // If all level tosses are in the same section and that section has at least 2 participants
    if tossesBySection.count == 1 {
        let sectionTossesArray = Array(tossesBySection.values)
        guard !sectionTossesArray.isEmpty else {
            return .anywhere  // Fallback if somehow empty
        }
        let sectionTosses = sectionTossesArray[0]
        let totalParticipants = sectionTosses.reduce(0) { max($0, $1.participants) }
        if totalParticipants >= 2 {
            return .sameSection  // 2.0 points
        }
    }
    
    // Level tosses performed anywhere in routine (not same section)
    return .anywhere  // 1.5 points
}

/// Score tosses for a routine
func scoreTosses(teamSize: Int, tossSkills: [TossSkill]) -> CategoryScore {
    let difficulty = tossDifficulty(teamSize: teamSize, tossSkills: tossSkills)
    
    return CategoryScore(
        difficulty: difficulty.rawValue,
        degreeOfDifficulty: 0.0,
        maxDifficulty: 2.0,
        maxDegreeOfDifficulty: 0.0
    )
}

// MARK: - Jumps Calculations

/// Calculate jump difficulty score
func jumpDifficulty(teamSize: Int, jumpSkills: [JumpSkill]) -> JumpDifficultyScore {
    let thresholds = standingTumblingThresholds(teamSize: teamSize)
    
    // Find advanced jumps performed by MAX
    let advancedJumpsByMax = jumpSkills.filter { jump in
        jump.participants >= thresholds.max && jump.isAdvanced
    }
    
    if advancedJumpsByMax.isEmpty {
        return .none
    }
    
    // Group by connection group to find connected sequences
    let connectedGroups = Dictionary(grouping: advancedJumpsByMax, by: { $0.connectionGroup ?? $0.skillId })
    
    for (_, groupJumps) in connectedGroups {
        let connectedJumps = groupJumps.filter { $0.isConnected }
        let additionalJumps = groupJumps.filter { !$0.isConnected }
        
        // Check for 3 connected advanced jumps
        if connectedJumps.count >= 3 {
            return .max  // 2.0 points
        }
        
        // Check for 2 connected + 1 additional advanced jump
        if connectedJumps.count >= 2 && additionalJumps.count >= 1 {
            return .max  // 2.0 points
        }
    }
    
    return .none
}

/// Score jumps for a routine
func scoreJumps(teamSize: Int, jumpSkills: [JumpSkill]) -> CategoryScore {
    // Per product decision: teams typically max jump difficulty.
    // Assume requirement satisfied (3 connected or 2+1 advanced) and award max difficulty.
    return CategoryScore(
        difficulty: JumpDifficultyScore.max.rawValue,
        degreeOfDifficulty: 0.0,
        maxDifficulty: 2.0,
        maxDegreeOfDifficulty: 0.0
    )
}

// MARK: - Pyramid Calculations

/// Score pyramid difficulty based on total pyramid skills and level-appropriate count
func scorePyramid(teamSize: Int, pyramidSkills: [String], levelAppropriateCount: Int) -> CategoryScore {
    // Determine range and interpolate within range based on total count up to 30
    let reachedHigh = levelAppropriateCount >= 4
    let rangeMin: Double = reachedHigh ? 3.5 : 3.0
    let rangeMax: Double = reachedHigh ? 4.0 : 3.5
    
    let clampedCount = min(max(pyramidSkills.count, 0), 30)
    let progress = Double(clampedCount) / 30.0
    let difficulty = rangeMin + (rangeMax - rangeMin) * progress
    
    return CategoryScore(
        difficulty: difficulty,
        degreeOfDifficulty: 0.0,
        maxDifficulty: 4.0,
        maxDegreeOfDifficulty: 0.0
    )
}
