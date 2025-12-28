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

    /// Calculate jump difficulty score
    static func jumpDifficulty(teamSize: Int, jumpSkills: [JumpSkill]) -> JumpDifficultyScore {
        guard let thresholds = UnitedTumblingRubric.row(forAthleteCount: teamSize) else {
            return .none
        }

        // Count level-appropriate jumps performed by MAJORITY or higher
        let levelJumps = jumpSkills.filter { jump in
            jump.participants >= thresholds.majority && jump.isLevelAppropriate
        }

        let uniqueJumpTypes = Set(levelJumps.map { $0.skillId })

        switch uniqueJumpTypes.count {
        case 2...:
            return .twoOrMore  // 1.5 points
        case 1:
            return .one  // 1.0 points
        default:
            return .none  // 0.0 points
        }
    }

    /// Calculate complete jumps score
    static func calculateJumpsScore(skills: [JumpSkill], teamSize: Int) -> CategoryScore {
        let difficulty = Self.jumpDifficulty(teamSize: teamSize, jumpSkills: skills)

        return CategoryScore(
            difficulty: difficulty.rawValue,
            degreeOfDifficulty: 0.0,
            maxParticipationBonus: 0.0,
            maxDifficulty: 2.0,
            maxDegreeOfDifficulty: 0.0,
            maxParticipationBonusPossible: 0.0
        )
    }
}
