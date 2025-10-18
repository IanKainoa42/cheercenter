import Foundation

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
public struct StandingPass {
    public let skillId: String
    public let skillName: String
    public let tier: SkillTier
    public let participants: Int
    public let isLevelAppropriate: Bool
    
    public init(skillId: String, skillName: String, tier: SkillTier, participants: Int, isLevelAppropriate: Bool) {
        self.skillId = skillId
        self.skillName = skillName
        self.tier = tier
        self.participants = participants
        self.isLevelAppropriate = isLevelAppropriate
    }
}

/// Running tumbling pass with participation data
public struct RunningPass {
    public let skillId: String
    public let skillName: String
    public let tier: SkillTier
    public let participants: Int
    public let isLevelAppropriate: Bool
    
    public init(skillId: String, skillName: String, tier: SkillTier, participants: Int, isLevelAppropriate: Bool) {
        self.skillId = skillId
        self.skillName = skillName
        self.tier = tier
        self.participants = participants
        self.isLevelAppropriate = isLevelAppropriate
    }
}

/// Stunt skill with participation data
public struct StuntSkill {
    public let skillId: String
    public let skillName: String
    public let tier: SkillTier
    public let participants: Int
    public let isLevelAppropriate: Bool
    
    public init(skillId: String, skillName: String, tier: SkillTier, participants: Int, isLevelAppropriate: Bool) {
        self.skillId = skillId
        self.skillName = skillName
        self.tier = tier
        self.participants = participants
        self.isLevelAppropriate = isLevelAppropriate
    }
}

/// Toss skill with participation and section data
public struct TossSkill {
    public let skillId: String
    public let skillName: String
    public let tier: SkillTier
    public let participants: Int
    public let isLevelAppropriate: Bool
    public let sectionName: String
    
    public init(skillId: String, skillName: String, tier: SkillTier, participants: Int, isLevelAppropriate: Bool, sectionName: String) {
        self.skillId = skillId
        self.skillName = skillName
        self.tier = tier
        self.participants = participants
        self.isLevelAppropriate = isLevelAppropriate
        self.sectionName = sectionName
    }
}

/// Jump skill with participation data
public struct JumpSkill {
    public let skillId: String
    public let skillName: String
    public let tier: SkillTier
    public let participants: Int
    public let isLevelAppropriate: Bool
    
    public init(skillId: String, skillName: String, tier: SkillTier, participants: Int, isLevelAppropriate: Bool) {
        self.skillId = skillId
        self.skillName = skillName
        self.tier = tier
        self.participants = participants
        self.isLevelAppropriate = isLevelAppropriate
    }
}

/// Pyramid skill with participation data
public struct PyramidSkill {
    public let skillId: String
    public let skillName: String
    public let tier: SkillTier
    public let participants: Int
    public let isLevelAppropriate: Bool
    
    public init(skillId: String, skillName: String, tier: SkillTier, participants: Int, isLevelAppropriate: Bool) {
        self.skillId = skillId
        self.skillName = skillName
        self.tier = tier
        self.participants = participants
        self.isLevelAppropriate = isLevelAppropriate
    }
}
