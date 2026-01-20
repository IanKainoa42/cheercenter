import Foundation

// MARK: - Input Data Models

/// Snapshot of skill data for pure calculations
public struct SkillSnapshot: Sendable {
    let name: String
    let difficulty: String?
    let sectionName: String?
    let stuntGroupHasMembers: Bool
    let athleteCount: Int
    let groupCount: Int
    let athleteIDs: Set<String>
    let tags: Set<SkillTag>
}

/// Snapshot of team data for pure calculations
public struct TeamSnapshot: Sendable {
    let size: Int
    let skills: [SkillSnapshot]
    let jumpBlockConfiguration: JumpBlockConfiguration?

    init(size: Int, skills: [SkillSnapshot], jumpBlockConfiguration: JumpBlockConfiguration? = nil)
    {
        self.size = size
        self.skills = skills
        self.jumpBlockConfiguration = jumpBlockConfiguration
    }
}

// MARK: - Skill Tiers

/// Skill difficulty tiers
public enum SkillTier: String, CaseIterable {
    case level = "Level"
    case advanced = "Advanced"
    case elite = "Elite"

    public var isAdvancedOrElite: Bool {
        self == .advanced || self == .elite
    }

    /// Convert difficulty string to SkillTier
    public static func from(difficulty: String) -> SkillTier {
        let lowercased = difficulty.lowercased()

        // Check for Elite first (most specific)
        if lowercased.contains("elite") {
            return .elite
        }
        // Then check for Advanced
        else if lowercased.contains("advanced") {
            return .advanced
        }
        // Default to Level
        else {
            return .level
        }
    }
}

// MARK: - Scoring Data Models

/// Standing tumbling pass with participation data
public struct StandingPass {
    public let skillId: String
    public let skillName: String
    public let tier: SkillTier
    public let participants: Int
    public let isLevelAppropriate: Bool
    public let athleteIDs: Set<String>  // Track individual athletes for spillover logic

    public init(
        skillId: String, skillName: String, tier: SkillTier, participants: Int,
        isLevelAppropriate: Bool, athleteIDs: Set<String> = []
    ) {
        self.skillId = skillId
        self.skillName = skillName
        self.tier = tier
        self.participants = participants
        self.isLevelAppropriate = isLevelAppropriate
        self.athleteIDs = athleteIDs
    }
}

/// Running tumbling pass with participation data
public struct RunningPass {
    public let skillId: String
    public let skillName: String
    public let tier: SkillTier
    public let participants: Int
    public let isLevelAppropriate: Bool
    public let athleteIDs: Set<String>

    public init(
        skillId: String, skillName: String, tier: SkillTier, participants: Int,
        isLevelAppropriate: Bool, athleteIDs: Set<String> = []
    ) {
        self.skillId = skillId
        self.skillName = skillName
        self.tier = tier
        self.participants = participants
        self.isLevelAppropriate = isLevelAppropriate
        self.athleteIDs = athleteIDs
    }
}

/// Stunt skill with participation data
public struct StuntSkill {
    public let skillId: String
    public let skillName: String
    public let tier: SkillTier
    public let participants: Int
    public let isLevelAppropriate: Bool

    public init(
        skillId: String, skillName: String, tier: SkillTier, participants: Int,
        isLevelAppropriate: Bool
    ) {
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

    public init(
        skillId: String, skillName: String, tier: SkillTier, participants: Int,
        isLevelAppropriate: Bool, sectionName: String
    ) {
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

    public init(
        skillId: String, skillName: String, tier: SkillTier, participants: Int,
        isLevelAppropriate: Bool
    ) {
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

    public init(
        skillId: String, skillName: String, tier: SkillTier, participants: Int,
        isLevelAppropriate: Bool
    ) {
        self.skillId = skillId
        self.skillName = skillName
        self.tier = tier
        self.participants = participants
        self.isLevelAppropriate = isLevelAppropriate
    }
}

// MARK: - Readiness Models

/// Status of a specific quantity metric (e.g., Stunt Quantity)
public struct QuantityStatus: Sendable {
    public let current: Int
    public let required: Int
    public let label: String  // e.g., "Majority", "Most", "Max"
    public let isComplete: Bool
    public let progress: Double

    public init(current: Int, required: Int, label: String) {
        self.current = current
        self.required = required
        self.label = label
        self.isComplete = current >= required
        self.progress = required > 0 ? min(Double(current) / Double(required), 1.0) : 0.0
    }
}

/// Represents the readiness status for all scoring categories
public struct ScoringReadiness: Sendable {
    // Stunts
    public let stuntQuantity: QuantityStatus
    public let stuntDifficultySkillsByMost: QuantityStatus
    public let stuntDegreeOfDifficulty: QuantityStatus
    public let stuntMaxParticipation: QuantityStatus

    // Standing Tumbling
    public let standingTumblingMajoritySync: QuantityStatus  // Majority performing same pass in same section
    public let standingTumblingMost: QuantityStatus  // Most performing a pass in same section

    // Running Tumbling
    public let runningTumblingCumulative: QuantityStatus  // Max participation cumulative
    public let runningTumblingMostSync: QuantityStatus  // Most performing same skill

    // Tosses
    public let tossQuantity: QuantityStatus

    // Jumps
    public let jumpQuantity: QuantityStatus

    // Pyramids
    public let pyramidSkillsCount: QuantityStatus  // Track 4 skills
    public let pyramidStructuresCount: QuantityStatus  // Track 2 structures

    public init(
        stuntQuantity: QuantityStatus,
        stuntDifficultySkillsByMost: QuantityStatus,
        stuntDegreeOfDifficulty: QuantityStatus,
        stuntMaxParticipation: QuantityStatus,
        standingTumblingMajoritySync: QuantityStatus,
        standingTumblingMost: QuantityStatus,
        runningTumblingCumulative: QuantityStatus,
        runningTumblingMostSync: QuantityStatus,
        tossQuantity: QuantityStatus,
        jumpQuantity: QuantityStatus,
        pyramidSkillsCount: QuantityStatus,
        pyramidStructuresCount: QuantityStatus
    ) {
        self.stuntQuantity = stuntQuantity
        self.stuntDifficultySkillsByMost = stuntDifficultySkillsByMost
        self.stuntDegreeOfDifficulty = stuntDegreeOfDifficulty
        self.stuntMaxParticipation = stuntMaxParticipation
        self.standingTumblingMajoritySync = standingTumblingMajoritySync
        self.standingTumblingMost = standingTumblingMost
        self.runningTumblingCumulative = runningTumblingCumulative
        self.runningTumblingMostSync = runningTumblingMostSync
        self.tossQuantity = tossQuantity
        self.jumpQuantity = jumpQuantity
        self.pyramidSkillsCount = pyramidSkillsCount
        self.pyramidStructuresCount = pyramidStructuresCount
    }

    public var overallProgress: Double {
        let metrics = [
            stuntQuantity,
            standingTumblingMajoritySync,
            standingTumblingMost,
            runningTumblingCumulative,
            runningTumblingMostSync,
            tossQuantity,
            jumpQuantity,
            pyramidSkillsCount,
            pyramidStructuresCount,
        ]
        let totalProgress = metrics.reduce(0.0) { $0 + $1.progress }
        return totalProgress / Double(metrics.count)
    }

    public var isFullyReady: Bool {
        overallProgress >= 1.0
    }
}
