import CheerRulesKit
import CoreData
import Foundation

/// Represents an incomplete mistake report during live tracking
/// Used to store mistakes that have been flagged but not fully detailed yet
struct PartialMistakeReport: Identifiable {
    let id = UUID()
    var skill: Skill?  // Optional: mistakes can be generic (e.g., building fall without specific skill)
    let timestamp: Date
    var mistakeType: PerformanceStatus?
    var athlete: Athlete?
    var stuntGroup: StuntGroup?

    init(skill: Skill? = nil, mistakeType: PerformanceStatus? = nil, timestamp: Date = Date()) {
        self.skill = skill
        self.mistakeType = mistakeType
        self.timestamp = timestamp
    }

    /// Returns true if all required fields are filled
    /// Requires mistakeType and at least one of: skill, athlete, or stuntGroup
    var isComplete: Bool {
        guard mistakeType != nil else { return false }
        return skill != nil || athlete != nil || stuntGroup != nil
    }

    /// Converts to a complete MistakeReport if all fields are filled
    /// Note: MistakeReport requires a skill, so this only works if skill is set
    func toMistakeReport() -> MistakeReport? {
        guard let type = mistakeType,
              let skill = skill else { return nil }
        return MistakeReport(
            skill: skill,
            mistakeType: type,
            athlete: athlete,
            stuntGroup: stuntGroup
        )
    }

    /// Returns a display name for the skill, or "Generic" if no skill
    var skillName: String {
        skill?.name ?? "Generic"
    }

    /// Returns a display description for the mistake (without the mistake type, which is shown separately)
    var displayDescription: String {
        var parts: [String] = []
        
        if let skill = skill {
            parts.append(skill.name ?? "Unknown Skill")
        } else if let group = stuntGroup {
            parts.append(group.name ?? "Stunt Group")
        } else if let athlete = athlete {
            parts.append(athlete.name ?? "Athlete")
        } else {
            parts.append("Generic")
        }
        
        return parts.joined(separator: " • ")
    }
}
