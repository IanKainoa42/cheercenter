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
    let isLevelAppropriate: Bool
    let sectionName: String
}

/// Jump skill with participation data
struct JumpSkill {
    let skillId: String
    let skillName: String
    let tier: SkillTier
    let participants: Int
    let isLevelAppropriate: Bool
}

/// Pyramid skill with participation data
struct PyramidSkill {
    let skillId: String
    let skillName: String
    let tier: SkillTier
    let participants: Int
    let isLevelAppropriate: Bool
}
