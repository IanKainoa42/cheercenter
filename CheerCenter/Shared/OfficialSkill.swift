import Foundation

// MARK: - Official Skill Data Model

public struct OfficialSkill: Identifiable, Sendable {
    public let id: String
    public let name: String
    public let difficulty: String
    public let isSequence: Bool
    public let sequenceSkills: String?
    public let category: String
    public let level: Int

    public let tags: Set<SkillTag>

    public init(
        name: String, difficulty: String, isSequence: Bool, sequenceSkills: String?,
        category: String, level: Int, tags: Set<SkillTag> = []
    ) {
        // Create unique ID combining level, category, difficulty, and name
        // This ensures uniqueness even if the same skill name appears in multiple categories
        // Handle empty strings and normalize for consistent IDs
        let normalizedCategory =
            category.isEmpty
            ? "unknown" : category.replacingOccurrences(of: " ", with: "_").lowercased()
        let normalizedDifficulty =
            difficulty.isEmpty
            ? "level_appropriate" : difficulty.replacingOccurrences(of: " ", with: "_").lowercased()
        let normalizedName =
            name.isEmpty ? "unnamed" : name.replacingOccurrences(of: " ", with: "_").lowercased()

        // Sanitize to remove any characters that might cause issues
        let sanitize: (String) -> String = { str in
            str.replacingOccurrences(of: "/", with: "_")
                .replacingOccurrences(of: "\\", with: "_")
                .replacingOccurrences(of: "|", with: "_")
                .replacingOccurrences(of: ":", with: "_")
                .replacingOccurrences(of: ";", with: "_")
                .replacingOccurrences(of: ",", with: "_")
                .replacingOccurrences(of: ".", with: "_")
                .replacingOccurrences(of: "?", with: "_")
                .replacingOccurrences(of: "!", with: "_")
                .replacingOccurrences(of: "(", with: "_")
                .replacingOccurrences(of: ")", with: "_")
                .replacingOccurrences(of: "[", with: "_")
                .replacingOccurrences(of: "]", with: "_")
                .replacingOccurrences(of: "{", with: "_")
                .replacingOccurrences(of: "}", with: "_")
        }

        let categoryKey = sanitize(normalizedCategory)
        let difficultyKey = sanitize(normalizedDifficulty)
        let nameKey = sanitize(normalizedName)

        self.id = "\(level)-\(categoryKey)-\(difficultyKey)-\(nameKey)"
        self.name = name
        self.difficulty = difficulty
        self.isSequence = isSequence
        self.sequenceSkills = sequenceSkills
        self.category = category
        self.level = level
        self.tags = tags
    }
}

// MARK: - Skill Tag Enum

/// Semantic tags describing attributes of a cheerleading skill
public enum SkillTag: Hashable, Sendable {
    // MARK: - Structural Categories
    case stunt
    case tumbling
    case jump
    case toss
    case pyramid

    // MARK: - Level & Difficulty
    case level(Int)
    case difficulty(String)  // "Elite", "Advanced", "Level Appropriate"

    // MARK: - Stunt Attributes
    case coed
    case assisted  // "with bracer"
    case inversion
    case release
    case dismount

    // MARK: - Position/Height
    case groundLevel
    case waistLevel
    case prepLevel
    case extendedLevel

    // MARK: - Movement
    case twist(Double)  // 0.25, 0.5, 1.0, 2.0
    case rotation(String)  // "forward", "backward"

    // MARK: - Specific Skill Types
    case ticToc
    case switchUp
    case lib
    case bodyPosition

    // MARK: - Tumbling Specific
    case standing
    case running
}
