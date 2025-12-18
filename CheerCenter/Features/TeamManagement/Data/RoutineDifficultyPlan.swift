import Foundation

/// United score sheet participation requirements
/// United score sheet participation requirements
public enum ParticipationRequirement: String, CaseIterable, Codable, Identifiable {
    case majority
    case most
    case max

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .majority:
            return "Majority"
        case .most:
            return "Most"
        case .max:
            return "Max"
        }
    }

    /// Short description that mirrors United score sheet terminology
    public var detail: String {
        switch self {
        case .majority:
            return "Majority (Rubric)"
        case .most:
            return "Most (Rubric)"
        case .max:
            return "Max (Rubric)"
        }
    }
}

/// Expected skill tier for a checklist slot
public enum SkillExpectation: String, Codable {
    case levelAppropriate
    case advanced
    case elite

    public var label: String {
        switch self {
        case .levelAppropriate:
            return "Level Appropriate"
        case .advanced:
            return "Advanced"
        case .elite:
            return "Elite"
        }
    }
}

/// Difficulty categories that map to the United score sheet
public enum RoutineDifficultyCategoryType: String, CaseIterable, Codable, Identifiable {
    case stunts
    case pyramid
    case tosses
    case standingTumbling
    case runningTumbling
    case jumps

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .stunts:
            return "Stunts"
        case .pyramid:
            return "Pyramid"
        case .tosses:
            return "Tosses"
        case .standingTumbling:
            return "Standing Tumbling"
        case .runningTumbling:
            return "Running Tumbling"
        case .jumps:
            return "Jumps"
        }
    }

    public var guidance: String {
        switch self {
        case .stunts:
            return "List stunt skills with group counts."
        case .pyramid:
            return "List pyramid skills with group counts."
        case .tosses:
            return "List toss skills with group counts."
        case .standingTumbling:
            return "List standing tumbling skills with participant counts."
        case .runningTumbling:
            return "List running tumbling skills with participant counts."
        case .jumps:
            return "List jump skills with participant counts."
        }
    }
}

public struct RoutineDifficultySkillSlot: Identifiable, Codable, Equatable {
    public let id: UUID
    /// Link to the underlying Core Data Skill entity
    public var definitionId: UUID?
    public var label: String
    public var requiredTier: SkillExpectation
    public var requiredParticipation: ParticipationRequirement?
    public var skillName: String

    public init(
        id: UUID = UUID(),
        definitionId: UUID? = nil,
        label: String,
        requiredTier: SkillExpectation,
        requiredParticipation: ParticipationRequirement? = nil,
        skillName: String = ""
    ) {
        self.id = id
        self.definitionId = definitionId
        self.label = label
        self.requiredTier = requiredTier
        self.requiredParticipation = requiredParticipation
        self.skillName = skillName
    }
}

public struct DifficultyParticipationDriver: Codable, Equatable {
    public var label: String
    /// Link to the underlying Core Data Skill entity
    public var definitionId: UUID?
    public var requirementOptions: [ParticipationRequirement]
    public var selectedRequirement: ParticipationRequirement
    public var skillName: String

    public init(
        label: String,
        definitionId: UUID? = nil,
        requirementOptions: [ParticipationRequirement] = ParticipationRequirement.allCases,
        selectedRequirement: ParticipationRequirement = .max,
        skillName: String = ""
    ) {
        self.label = label
        self.definitionId = definitionId
        self.requirementOptions = requirementOptions
        self.selectedRequirement = selectedRequirement
        self.skillName = skillName
    }
}

public struct RoutineDifficultyCategoryPlan: Identifiable, Codable, Equatable {
    public let id: UUID
    public var type: RoutineDifficultyCategoryType
    public var overview: String
    public var skillSlots: [RoutineDifficultySkillSlot]
    public var participationDriver: DifficultyParticipationDriver?
    public var notes: String
    // Skills with group counts for stunts, tosses, and pyramid
    public var skillGroups: [SkillGroupEntry]

    public init(
        id: UUID = UUID(),
        type: RoutineDifficultyCategoryType,
        overview: String,
        skillSlots: [RoutineDifficultySkillSlot] = [],
        participationDriver: DifficultyParticipationDriver? = nil,
        notes: String = "",
        skillGroups: [SkillGroupEntry] = []
    ) {
        self.id = id
        self.type = type
        self.overview = overview
        self.skillSlots = skillSlots
        self.participationDriver = participationDriver
        self.notes = notes
        self.skillGroups = skillGroups
    }

    // Custom Codable for backward compatibility with pyramidSkills
    enum CodingKeys: String, CodingKey {
        case id, type, overview, skillSlots, participationDriver, notes, skillGroups
        case pyramidSkills  // Legacy key
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        type = try container.decode(RoutineDifficultyCategoryType.self, forKey: .type)
        overview = try container.decode(String.self, forKey: .overview)
        skillSlots =
            try container.decodeIfPresent([RoutineDifficultySkillSlot].self, forKey: .skillSlots)
            ?? []
        participationDriver = try container.decodeIfPresent(
            DifficultyParticipationDriver.self, forKey: .participationDriver)
        notes = try container.decodeIfPresent(String.self, forKey: .notes) ?? ""

        // Try to decode skillGroups first, fall back to pyramidSkills for backward compatibility
        if let groups = try? container.decodeIfPresent([SkillGroupEntry].self, forKey: .skillGroups)
        {
            skillGroups = groups
        } else if let pyramidSkills = try? container.decodeIfPresent(
            [SkillGroupEntry].self, forKey: .pyramidSkills)
        {
            skillGroups = pyramidSkills
        } else {
            skillGroups = []
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(type, forKey: .type)
        try container.encode(overview, forKey: .overview)
        try container.encode(skillSlots, forKey: .skillSlots)
        try container.encodeIfPresent(participationDriver, forKey: .participationDriver)
        try container.encode(notes, forKey: .notes)
        try container.encode(skillGroups, forKey: .skillGroups)
    }
}

/// Simple entry for skills with participant counts (used for stunts, tosses, pyramid)
public struct SkillGroupEntry: Identifiable, Codable, Equatable {
    public let id: UUID
    /// Link to the underlying Core Data Skill entity
    public var definitionId: UUID?
    public var skillName: String
    public var participantCount: Int
    public var unassignedCount: Int

    public init(
        id: UUID = UUID(), 
        definitionId: UUID? = nil,
        skillName: String = "", 
        participantCount: Int = 0,
        unassignedCount: Int = 0
    ) {
        self.id = id
        self.definitionId = definitionId
        self.skillName = skillName
        self.participantCount = participantCount
        self.unassignedCount = unassignedCount
    }
}

/// Legacy type alias for backward compatibility
typealias PyramidSkillEntry = SkillGroupEntry

enum UnitedDifficultyTemplate {
    /// Default checklist that mirrors the United score sheet expectations
    static func defaultCategories() -> [RoutineDifficultyCategoryPlan] {
        RoutineDifficultyCategoryType.allCases.map { type in
            switch type {
            case .stunts:
                // Stunts: four elite/advanced slots with MOST participation requirement
                let skillSlots = [
                    RoutineDifficultySkillSlot(
                        label: "Elite Slot 1",
                        requiredTier: .elite,
                        requiredParticipation: .most,
                        skillName: ""
                    ),
                    RoutineDifficultySkillSlot(
                        label: "Elite Slot 2",
                        requiredTier: .elite,
                        requiredParticipation: .most,
                        skillName: ""
                    ),
                    RoutineDifficultySkillSlot(
                        label: "Elite Slot 3",
                        requiredTier: .elite,
                        requiredParticipation: .most,
                        skillName: ""
                    ),
                    RoutineDifficultySkillSlot(
                        label: "Advanced Slot",
                        requiredTier: .advanced,
                        requiredParticipation: .most,
                        skillName: ""
                    ),
                ]
                let participationDriver = DifficultyParticipationDriver(
                    label: "Max Participation Skill",
                    selectedRequirement: .max,
                    skillName: ""
                )
                let skillGroups = [
                    SkillGroupEntry(skillName: "", participantCount: 0),
                    SkillGroupEntry(skillName: "", participantCount: 0),
                    SkillGroupEntry(skillName: "", participantCount: 0),
                    SkillGroupEntry(skillName: "", participantCount: 0),
                ]
                return RoutineDifficultyCategoryPlan(
                    type: type,
                    overview: type.guidance,
                    skillSlots: skillSlots,
                    participationDriver: participationDriver,
                    skillGroups: skillGroups
                )
            case .standingTumbling:
                // Standing Tumbling: two DoD buckets with participation requirements
                let skillSlots = [
                    RoutineDifficultySkillSlot(
                        label: "Bucket A",
                        requiredTier: .levelAppropriate,
                        requiredParticipation: .most,
                        skillName: ""
                    ),
                    RoutineDifficultySkillSlot(
                        label: "Bucket B",
                        requiredTier: .levelAppropriate,
                        requiredParticipation: .majority,
                        skillName: ""
                    ),
                ]
                let participationDriver = DifficultyParticipationDriver(
                    label: "Standing MPD Skill",
                    selectedRequirement: .max,
                    skillName: ""
                )
                let skillGroups = [
                    SkillGroupEntry(skillName: "", participantCount: 0),
                    SkillGroupEntry(skillName: "", participantCount: 0),
                ]
                return RoutineDifficultyCategoryPlan(
                    type: type,
                    overview: type.guidance,
                    skillSlots: skillSlots,
                    participationDriver: participationDriver,
                    skillGroups: skillGroups
                )
            case .runningTumbling:
                // Running Tumbling: two elite passes with participation requirements
                let skillSlots = [
                    RoutineDifficultySkillSlot(
                        label: "Elite Pass 1",
                        requiredTier: .elite,
                        requiredParticipation: .most,
                        skillName: ""
                    ),
                    RoutineDifficultySkillSlot(
                        label: "Elite Pass 2",
                        requiredTier: .elite,
                        requiredParticipation: .majority,
                        skillName: ""
                    ),
                ]
                let participationDriver = DifficultyParticipationDriver(
                    label: "Running MPD Skill",
                    selectedRequirement: .max,
                    skillName: ""
                )
                let skillGroups = [
                    SkillGroupEntry(skillName: "", participantCount: 0),
                    SkillGroupEntry(skillName: "", participantCount: 0),
                ]
                return RoutineDifficultyCategoryPlan(
                    type: type,
                    overview: type.guidance,
                    skillSlots: skillSlots,
                    participationDriver: participationDriver,
                    skillGroups: skillGroups
                )
            case .pyramid:
                // Pyramid: skills with participant counts
                let skillGroups = [
                    SkillGroupEntry(skillName: "", participantCount: 0),
                    SkillGroupEntry(skillName: "", participantCount: 0),
                    SkillGroupEntry(skillName: "", participantCount: 0),
                    SkillGroupEntry(skillName: "", participantCount: 0),
                ]
                return RoutineDifficultyCategoryPlan(
                    type: type,
                    overview: type.guidance,
                    skillGroups: skillGroups
                )
            case .tosses:
                // Tosses: skills with participant counts
                let skillGroups = [
                    SkillGroupEntry(skillName: "", participantCount: 0),
                    SkillGroupEntry(skillName: "", participantCount: 0),
                ]
                return RoutineDifficultyCategoryPlan(
                    type: type,
                    overview: type.guidance,
                    skillGroups: skillGroups
                )
            case .jumps:
                // Jumps: skills with participant counts
                let skillGroups = [
                    SkillGroupEntry(skillName: "", participantCount: 0),
                    SkillGroupEntry(skillName: "", participantCount: 0),
                ]
                return RoutineDifficultyCategoryPlan(
                    type: type,
                    overview: type.guidance,
                    skillGroups: skillGroups
                )
            }
        }
    }
}
