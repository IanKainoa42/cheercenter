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
    
    public init(name: String, difficulty: String, isSequence: Bool, sequenceSkills: String?, category: String, level: Int) {
        // Create unique ID combining level, category, difficulty, and name
        // This ensures uniqueness even if the same skill name appears in multiple categories
        // Handle empty strings and normalize for consistent IDs
        let normalizedCategory = category.isEmpty ? "unknown" : category.replacingOccurrences(of: " ", with: "_").lowercased()
        let normalizedDifficulty = difficulty.isEmpty ? "level_appropriate" : difficulty.replacingOccurrences(of: " ", with: "_").lowercased()
        let normalizedName = name.isEmpty ? "unnamed" : name.replacingOccurrences(of: " ", with: "_").lowercased()
        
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
    }
}
