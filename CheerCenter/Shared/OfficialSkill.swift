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
        self.id = "\(level)-\(name)" // Create unique ID combining level and name
        self.name = name
        self.difficulty = difficulty
        self.isSequence = isSequence
        self.sequenceSkills = sequenceSkills
        self.category = category
        self.level = level
    }
}
