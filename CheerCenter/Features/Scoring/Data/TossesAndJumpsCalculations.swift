import Foundation

// MARK: - Tosses Calculations

struct TossesAndJumpsCalculations {
    /// Calculate toss difficulty score
    static func tossDifficulty(teamSize: Int, tossSkills: [TossSkill]) -> TossDifficultyScore {
        // Check for level-appropriate tosses
        let levelTosses = tossSkills.filter { toss in
            toss.isLevelAppropriate
        }

        if levelTosses.isEmpty {
            return .none
        }

        // Check if level tosses are performed in same section
        let tossesBySection = Dictionary(grouping: levelTosses) { $0.sectionName }

        // If all level tosses are in the same section and that section has at least 2 participants
        if tossesBySection.count == 1 {
            let sectionTossesArray = Array(tossesBySection.values)
            guard !sectionTossesArray.isEmpty else {
                return .anywhere  // Fallback if somehow empty
            }
            let sectionTosses = sectionTossesArray[0]
            let totalParticipants = sectionTosses.reduce(0) { max($0, $1.participants) }

            // Use Rubric for Majority Groups
            // Default to 2 groups if rubric lookup fails
            var majorityGroups = 2
            if let row = UnitedBuildingRubric.tossRow(forAthleteCount: teamSize) {
                majorityGroups = row.majorityGroups
            }

            if totalParticipants >= majorityGroups {
                return .sameSection  // 2.0 points
            }
        }

        // Level tosses performed anywhere in routine (not same section)
        return .anywhere  // 1.5 points
    }

    /// Calculate complete tosses score
    static func calculateTossesScore(skills: [TossSkill], teamSize: Int) -> CategoryScore {
        let difficulty = Self.tossDifficulty(teamSize: teamSize, tossSkills: skills)

        #if DEBUG
            print("🎪 TOSSES DEBUG:")
            print("  Team Size: \(teamSize)")
            print("  Total Toss Skills: \(skills.count)")
            for skill in skills.prefix(5) {
                print(
                    "    - \(skill.skillName): \(skill.participants) groups, tier: \(skill.tier), level: \(skill.isLevelAppropriate)"
                )
            }
            print("  Difficulty Score: \(difficulty.rawValue)")
        #endif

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

        #if DEBUG
            if let thresholds = UnitedTumblingRubric.row(forAthleteCount: teamSize) {
                print("🤸 JUMPS DEBUG:")
                print("  Team Size: \(teamSize)")
                print("  Majority Threshold: \(thresholds.majority)")
                print("  Total Jump Skills: \(skills.count)")
                for skill in skills.prefix(5) {
                    print(
                        "    - \(skill.skillName): \(skill.participants) athletes, tier: \(skill.tier), level: \(skill.isLevelAppropriate)"
                    )
                }
                print("  Difficulty Score: \(difficulty.rawValue)")
            }
        #endif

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
