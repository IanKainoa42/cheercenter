import Foundation

/// United score sheet participation requirements
enum ParticipationRequirement: String, CaseIterable, Codable, Identifiable {
    case majority
    case most
    case max

    var id: String { rawValue }

    var displayName: String {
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
    var detail: String {
        switch self {
        case .majority:
            return "50%+ athletes"
        case .most:
            return "60%+ athletes"
        case .max:
            return "All athletes"
        }
    }
}

/// Expected skill tier for a checklist slot
enum SkillExpectation: String, Codable {
    case levelAppropriate
    case advanced
    case elite

    var label: String {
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
enum RoutineDifficultyCategoryType: String, CaseIterable, Codable, Identifiable {
    case stunts
    case pyramid
    case tosses
    case standingTumbling
    case runningTumbling
    case jumps

    var id: String { rawValue }

    var displayName: String {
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

    var guidance: String {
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

struct RoutineDifficultySkillSlot: Identifiable, Codable, Equatable {
    let id: UUID
    var label: String
    var requiredTier: SkillExpectation
    var requiredParticipation: ParticipationRequirement?
    var skillName: String

    init(
        id: UUID = UUID(),
        label: String,
        requiredTier: SkillExpectation,
        requiredParticipation: ParticipationRequirement? = nil,
        skillName: String = ""
    ) {
        self.id = id
        self.label = label
        self.requiredTier = requiredTier
        self.requiredParticipation = requiredParticipation
        self.skillName = skillName
    }
}

struct DifficultyParticipationDriver: Codable, Equatable {
    var label: String
    var requirementOptions: [ParticipationRequirement]
    var selectedRequirement: ParticipationRequirement
    var skillName: String

    init(
        label: String,
        requirementOptions: [ParticipationRequirement] = ParticipationRequirement.allCases,
        selectedRequirement: ParticipationRequirement = .max,
        skillName: String = ""
    ) {
        self.label = label
        self.requirementOptions = requirementOptions
        self.selectedRequirement = selectedRequirement
        self.skillName = skillName
    }
}

struct RoutineDifficultyCategoryPlan: Identifiable, Codable, Equatable {
    let id: UUID
    var type: RoutineDifficultyCategoryType
    var overview: String
    var skillSlots: [RoutineDifficultySkillSlot]
    var participationDriver: DifficultyParticipationDriver?
    var notes: String
    // Skills with group counts for stunts, tosses, and pyramid
    var skillGroups: [SkillGroupEntry]

    init(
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
        case pyramidSkills // Legacy key
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        type = try container.decode(RoutineDifficultyCategoryType.self, forKey: .type)
        overview = try container.decode(String.self, forKey: .overview)
        skillSlots = try container.decodeIfPresent([RoutineDifficultySkillSlot].self, forKey: .skillSlots) ?? []
        participationDriver = try container.decodeIfPresent(DifficultyParticipationDriver.self, forKey: .participationDriver)
        notes = try container.decodeIfPresent(String.self, forKey: .notes) ?? ""
        
        // Try to decode skillGroups first, fall back to pyramidSkills for backward compatibility
        if let groups = try? container.decodeIfPresent([SkillGroupEntry].self, forKey: .skillGroups) {
            skillGroups = groups
        } else if let pyramidSkills = try? container.decodeIfPresent([SkillGroupEntry].self, forKey: .pyramidSkills) {
            skillGroups = pyramidSkills
        } else {
            skillGroups = []
        }
    }
    
    func encode(to encoder: Encoder) throws {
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

/// Simple entry for skills with group counts (used for stunts, tosses, pyramid)
struct SkillGroupEntry: Identifiable, Codable, Equatable {
    let id: UUID
    var skillName: String
    var groupCount: Int
    
    init(id: UUID = UUID(), skillName: String = "", groupCount: Int = 0) {
        self.id = id
        self.skillName = skillName
        self.groupCount = groupCount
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
                    )
                ]
                let participationDriver = DifficultyParticipationDriver(
                    label: "Max Participation Skill",
                    selectedRequirement: .max,
                    skillName: ""
                )
                let skillGroups = [
                    SkillGroupEntry(skillName: "", groupCount: 0),
                    SkillGroupEntry(skillName: "", groupCount: 0),
                    SkillGroupEntry(skillName: "", groupCount: 0),
                    SkillGroupEntry(skillName: "", groupCount: 0)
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
                    )
                ]
                let participationDriver = DifficultyParticipationDriver(
                    label: "Standing MPD Skill",
                    selectedRequirement: .max,
                    skillName: ""
                )
                let skillGroups = [
                    SkillGroupEntry(skillName: "", groupCount: 0),
                    SkillGroupEntry(skillName: "", groupCount: 0)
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
                    )
                ]
                let participationDriver = DifficultyParticipationDriver(
                    label: "Running MPD Skill",
                    selectedRequirement: .max,
                    skillName: ""
                )
                let skillGroups = [
                    SkillGroupEntry(skillName: "", groupCount: 0),
                    SkillGroupEntry(skillName: "", groupCount: 0)
                ]
                return RoutineDifficultyCategoryPlan(
                    type: type,
                    overview: type.guidance,
                    skillSlots: skillSlots,
                    participationDriver: participationDriver,
                    skillGroups: skillGroups
                )
            case .pyramid:
                // Pyramid: skills with group counts
                let skillGroups = [
                    SkillGroupEntry(skillName: "", groupCount: 0),
                    SkillGroupEntry(skillName: "", groupCount: 0),
                    SkillGroupEntry(skillName: "", groupCount: 0),
                    SkillGroupEntry(skillName: "", groupCount: 0)
                ]
                return RoutineDifficultyCategoryPlan(
                    type: type,
                    overview: type.guidance,
                    skillGroups: skillGroups
                )
            case .tosses:
                // Tosses: skills with group counts
                let skillGroups = [
                    SkillGroupEntry(skillName: "", groupCount: 0),
                    SkillGroupEntry(skillName: "", groupCount: 0)
                ]
                return RoutineDifficultyCategoryPlan(
                    type: type,
                    overview: type.guidance,
                    skillGroups: skillGroups
                )
            case .jumps:
                // Jumps: skills with participant counts
                let skillGroups = [
                    SkillGroupEntry(skillName: "", groupCount: 0),
                    SkillGroupEntry(skillName: "", groupCount: 0)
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
