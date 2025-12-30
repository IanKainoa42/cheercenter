import Foundation

extension OfficialSkillsData {
    /// Returns a list of hybrid skills that count as both Jumps and Standing Tumbling.
    /// These allow teams to satisfy jump requirements within their tumbling sections.
    static func getHybridSkills(for level: Int) -> [OfficialSkill] {
        var skills: [OfficialSkill] = []

        // Define common hybrid skills
        // These are categorized as Standing Tumbling but tagged as Jumps as well

        // Toe Touch - Tuck (Level 4+)
        if level >= 4 {
            skills.append(
                OfficialSkill(
                    name: "Toe Touch - Tuck",
                    difficulty: "Advanced Level Appropriate",
                    isSequence: true,
                    sequenceSkills: nil,
                    category: SkillConstants.Category.standingTumbling,
                    level: level,
                    tags: [
                        .jump,
                        .tumbling,
                        .standing,
                        .level(level),
                        .difficulty(SkillConstants.Difficulty.advanced),
                    ]
                )
            )
        }

        // Toe Touch - BHS - Tuck (Level 4+)
        if level >= 4 {
            skills.append(
                OfficialSkill(
                    name: "Toe Touch - BHS - Tuck",
                    difficulty: "Elite Level Appropriate",
                    isSequence: true,
                    sequenceSkills: nil,
                    category: SkillConstants.Category.standingTumbling,
                    level: level,
                    tags: [
                        .jump,
                        .tumbling,
                        .standing,
                        .level(level),
                        .difficulty(SkillConstants.Difficulty.elite),
                    ]
                )
            )
        }

        // Toe Touch - BHS - Layout (Level 5+)
        if level >= 5 {
            skills.append(
                OfficialSkill(
                    name: "Toe Touch - BHS - Layout",
                    difficulty: "Elite Level Appropriate",
                    isSequence: true,
                    sequenceSkills: nil,
                    category: SkillConstants.Category.standingTumbling,
                    level: level,
                    tags: [
                        .jump,
                        .tumbling,
                        .standing,
                        .level(level),
                        .difficulty(SkillConstants.Difficulty.elite),
                    ]
                )
            )
        }

        // Toe Touch - BHS - Full (Level 6)
        if level == 6 {
            skills.append(
                OfficialSkill(
                    name: "Toe Touch - BHS - Full",
                    difficulty: "Elite Level Appropriate",
                    isSequence: true,
                    sequenceSkills: nil,
                    category: SkillConstants.Category.standingTumbling,
                    level: level,
                    tags: [
                        .jump,
                        .tumbling,
                        .standing,
                        .level(level),
                        .difficulty(SkillConstants.Difficulty.elite),
                    ]
                )
            )
        }

        return skills
    }
}
