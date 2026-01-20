import Foundation

extension OfficialSkillsData {
    /// Returns the standard list of jump skills available for any level.
    /// These are typically considered "Advanced Level Appropriate" as requested.
    static func getStandardJumps(for level: Int) -> [OfficialSkill] {
        return [
            OfficialSkill(
                name: "Toe Touch",
                difficulty: SkillConstants.Difficulty.advanced,
                isSequence: false,
                sequenceSkills: nil,
                category: SkillConstants.Category.jumps,
                level: level,
                tags: [.jump, .level(level), .difficulty(SkillConstants.Difficulty.advanced)]
            ),
            OfficialSkill(
                name: "Left Hurdler",
                difficulty: SkillConstants.Difficulty.advanced,
                isSequence: false,
                sequenceSkills: nil,
                category: SkillConstants.Category.jumps,
                level: level,
                tags: [.jump, .level(level), .difficulty(SkillConstants.Difficulty.advanced)]
            ),
            OfficialSkill(
                name: "Right Hurdler",
                difficulty: SkillConstants.Difficulty.advanced,
                isSequence: false,
                sequenceSkills: nil,
                category: SkillConstants.Category.jumps,
                level: level,
                tags: [.jump, .level(level), .difficulty(SkillConstants.Difficulty.advanced)]
            ),
            OfficialSkill(
                name: "Pike Jump",
                difficulty: SkillConstants.Difficulty.advanced,
                isSequence: false,
                sequenceSkills: nil,
                category: SkillConstants.Category.jumps,
                level: level,
                tags: [.jump, .level(level), .difficulty(SkillConstants.Difficulty.advanced)]
            ),
            OfficialSkill(
                name: "Tuck Jump",
                difficulty: SkillConstants.Difficulty.levelAppropriate,
                isSequence: false,
                sequenceSkills: nil,
                category: SkillConstants.Category.jumps,
                level: level,
                tags: [
                    .jump, .level(level), .difficulty(SkillConstants.Difficulty.levelAppropriate),
                ]
            ),
            OfficialSkill(
                name: "Spread Eagle",
                difficulty: SkillConstants.Difficulty.levelAppropriate,
                isSequence: false,
                sequenceSkills: nil,
                category: SkillConstants.Category.jumps,
                level: level,
                tags: [
                    .jump, .level(level), .difficulty(SkillConstants.Difficulty.levelAppropriate),
                ]
            ),
            OfficialSkill(
                name: "Double Nine",
                difficulty: SkillConstants.Difficulty.advanced,
                isSequence: false,
                sequenceSkills: nil,
                category: SkillConstants.Category.jumps,
                level: level,
                tags: [.jump, .level(level), .difficulty(SkillConstants.Difficulty.advanced)]
            ),
            OfficialSkill(
                name: "Herkie",
                difficulty: SkillConstants.Difficulty.advanced,
                isSequence: false,
                sequenceSkills: nil,
                category: SkillConstants.Category.jumps,
                level: level,
                tags: [.jump, .level(level), .difficulty(SkillConstants.Difficulty.advanced)]
            ),
        ]
    }
}
