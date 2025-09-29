import Foundation

// MARK: - Core Scoring Models

/// Represents the difficulty and degree of difficulty for a specific category
struct CategoryScore {
    let difficulty: Double
    let degreeOfDifficulty: Double
    let maxDifficulty: Double
    let maxDegreeOfDifficulty: Double
    
    var total: Double { difficulty + degreeOfDifficulty }
    var maxTotal: Double { maxDifficulty + maxDegreeOfDifficulty }
    var percentage: Double { maxTotal > 0 ? (total / maxTotal) * 100 : 0 }
}

/// Represents the complete scoring breakdown for a routine
struct RoutineScore {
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

// MARK: - Input Data Models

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
    
    // Pass 1: Find the highest tier skill with MAJORITY participation
    let majorityPasses = bestBySkill.values.filter { pass in
        guard let band = participationBand(for: pass.participants, thresholds: thresholds) else { return false }
        return band == .majority
    }
    
    if let pass1 = majorityPasses.max(by: { a, b in
        // Prioritize by tier: Elite > Advanced > Level
        func tierRank(_ tier: SkillTier) -> Int {
            switch tier {
            case .elite: return 3
            case .advanced: return 2
            case .level: return 1
            }
        }
        return tierRank(a.tier) < tierRank(b.tier)
    }) {
        let key = DoDBandKey(passNumber: 1, tier: pass1.tier, band: .majority)
        if let points = standingDoDPoints[key] {
            totalDoD += points
        }
        
        // Pass 2: Find the highest tier skill with MOST participation (different from Pass 1)
        let mostPasses = bestBySkill.values.filter { pass in
            guard let band = participationBand(for: pass.participants, thresholds: thresholds) else { return false }
            return band == .most && pass.skillId != pass1.skillId
        }
        
        if let pass2 = mostPasses.max(by: { a, b in
            // Prioritize by tier: Elite > Advanced > Level
            func tierRank(_ tier: SkillTier) -> Int {
                switch tier {
                case .elite: return 3
                case .advanced: return 2
                case .level: return 1
                }
            }
            return tierRank(a.tier) < tierRank(b.tier)
        }) {
            let key2 = DoDBandKey(passNumber: 2, tier: pass2.tier, band: .most)
            if let points2 = standingDoDPoints[key2] {
                totalDoD += points2
            }
        }
    }
    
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
    
    // Count different level-appropriate skills performed by MOST
    let differentLevelSkills = levelSkillsByMost.filter { skill in
        skill.participants >= thresholds.most && skill.isLevelAppropriate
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
/// 4 different skills by MOST, each worth 0.1 (Advanced) or 0.2 (Elite)
func stuntDoD(teamSize: Int, skills: [StuntSkill]) -> Double {
    let thresholds = buildingQuantityThresholds(teamSize: teamSize)
    
    // Find skills performed by MOST that are Advanced/Elite
    let mostSkills = skills.filter { skill in
        skill.participants >= thresholds.most && skill.tier.isAdvancedOrElite
    }
    
    // Group by skill ID and take best tier for each
    let skillsByType = Dictionary(grouping: mostSkills, by: { $0.skillId })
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
            degreeOfDifficulty: degreeOfDifficulty + maxParticipation,
            maxDifficulty: 4.5,
            maxDegreeOfDifficulty: maxDegreeOfDifficulty + maxMaxParticipation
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
    let thresholds = buildingQuantityThresholds(teamSize: teamSize)
    
    // Check for level-appropriate tosses by MAJORITY
    let levelTosses = tossSkills.filter { toss in
        toss.participants >= thresholds.majority && toss.isLevelAppropriate
    }
    
    if levelTosses.isEmpty {
        return .none
    }
    
    // Check if MAJORITY performs level tosses in same section
    let tossesBySection = Dictionary(grouping: levelTosses, by: { $0.sectionId })
    
    for (_, sectionTosses) in tossesBySection {
        let totalParticipants = sectionTosses.reduce(0) { max($0, $1.participants) }
        if totalParticipants >= thresholds.majority {
            return .sameSection  // 2.0 points
        }
    }
    
    // MAJORITY performs level tosses anywhere in routine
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

// MARK: - Extensions

extension CategoryScore {
    var isMaximized: Bool { percentage >= 95.0 }
    var needsImprovement: Bool { percentage < 70.0 }
    
    var status: String {
        if isMaximized { return "Maximized" }
        if needsImprovement { return "Needs Improvement" }
        return "Good"
    }
}
