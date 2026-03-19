import Foundation

// MARK: - Tosses Calculations

struct TossesAndJumpsCalculations {
    /// Calculate toss difficulty score
    static func tossDifficulty(teamSize: Int, tossSkills: [TossSkill]) -> TossDifficultyScore {
        // Get MAJORITY threshold for tosses
        // Default to 2 groups if rubric lookup fails
        var majorityGroups = 2
        if let row = UnitedBuildingRubric.tossRow(forAthleteCount: teamSize) {
            majorityGroups = row.majorityGroups
        }

        // Filter for level-appropriate tosses performed by MAJORITY or higher
        let levelTossesByMajority = tossSkills.filter { toss in
            toss.isLevelAppropriate && toss.participants >= majorityGroups
        }

        if levelTossesByMajority.isEmpty {
            return .none
        }

        // Check if level tosses performed by MAJORITY are in same section
        let tossesBySection = Dictionary(grouping: levelTossesByMajority) { $0.sectionName }

        // If all level tosses (performed by MAJORITY) are in the same section
        if tossesBySection.count == 1 {
            return .sameSection  // 2.0 points
        }

        // Level tosses performed by MAJORITY anywhere in routine (not same section)
        return .anywhere  // 1.5 points
    }

    /// Calculate complete tosses score
    static func calculateTossesScore(skills: [TossSkill], teamSize: Int) -> CategoryScore {
        let difficulty = Self.tossDifficulty(teamSize: teamSize, tossSkills: skills)

        return CategoryScore(
            difficulty: difficulty.rawValue,
            degreeOfDifficulty: 0.0,
            maxParticipationBonus: 0.0,
            maxDifficulty: 2.0,
            maxDegreeOfDifficulty: 0.0,
            maxParticipationBonusPossible: 0.0
        )
    }

    // MARK: - Jumps Calculations

    /// Calculate jump difficulty score based on block configuration and variety
    /// Scoring rules:
    /// - 3 jumps by MAX with 2+ different types = 2.0
    /// - 3 jumps with only 1 type (no variety) = 1.5
    /// - 2 jumps = 1.5
    /// - Less than 2 jumps = 0.5 (minimum)
    static func jumpDifficulty(teamSize: Int, jumpSkills: [JumpSkill]) -> JumpDifficultyScore {
        guard let thresholds = UnitedTumblingRubric.row(forAthleteCount: teamSize) else {
            return .minimum
        }

        // Filter for level-appropriate jumps performed by MAX
        let maxJumps = jumpSkills.filter { jump in
            jump.participants >= thresholds.max && jump.isLevelAppropriate
        }

        // Also count jumps by any participation level for fallback scoring
        let allLevelJumps = jumpSkills.filter { $0.isLevelAppropriate }

        let totalJumps = maxJumps.count
        let uniqueJumpTypes = Set(maxJumps.lazy.map { $0.skillName.lowercased() })
        let hasVariety = uniqueJumpTypes.count >= 2

        // Scoring logic based on block configuration
        switch totalJumps {
        case 3...:
            // 3+ jumps by MAX
            if hasVariety {
                return .threeWithVariety  // 2.0 points
            } else {
                return .threeWithoutVariety  // 1.5 points (no variety)
            }
        case 2:
            // 2 jumps by MAX
            return .twoJumps  // 1.5 points
        default:
            // Check if there are at least 2 jumps at any participation level
            if allLevelJumps.count >= 2 {
                return .twoJumps  // 1.5 points
            }
            return .minimum  // 0.5 points
        }
    }

    /// Calculate complete jumps score
    /// If a JumpBlockConfiguration is provided, use its expectedScore directly
    /// Otherwise, calculate based on individual jump skills in the routine
    static func calculateJumpsScore(
        skills: [JumpSkill], teamSize: Int, jumpBlockConfiguration: JumpBlockConfiguration? = nil
    ) -> CategoryScore {
        // If jump block configuration is available, use its expected score
        if let config = jumpBlockConfiguration, config.isComplete {
            return CategoryScore(
                difficulty: config.expectedScore,
                degreeOfDifficulty: 0.0,
                maxParticipationBonus: 0.0,
                maxDifficulty: 2.0,
                maxDegreeOfDifficulty: 0.0,
                maxParticipationBonusPossible: 0.0
            )
        }

        // Fall back to skill-based calculation
        let difficulty = Self.jumpDifficulty(teamSize: teamSize, jumpSkills: skills)

        return CategoryScore(
            difficulty: difficulty.score,
            degreeOfDifficulty: 0.0,
            maxParticipationBonus: 0.0,
            maxDifficulty: 2.0,
            maxDegreeOfDifficulty: 0.0,
            maxParticipationBonusPossible: 0.0
        )
    }
}
