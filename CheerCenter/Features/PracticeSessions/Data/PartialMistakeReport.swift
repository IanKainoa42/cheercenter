import CoreData
import Foundation

/// Represents an incomplete mistake report during live tracking
/// Used to store mistakes that have been flagged but not fully detailed yet
struct PartialMistakeReport: Identifiable {
    let id = UUID()
    let skill: Skill  // ← FIXED: Now using typed Skill instead of NSManagedObject
    let timestamp: Date
    var mistakeType: PerformanceStatus?
    var athlete: Athlete?
    var stuntGroup: StuntGroup?

    init(skill: Skill, timestamp: Date = Date()) {
        self.skill = skill
        self.timestamp = timestamp
    }

    /// Returns true if all required fields are filled
    var isComplete: Bool {
        mistakeType != nil && (athlete != nil || stuntGroup != nil)
    }

    /// Converts to a complete MistakeReport if all fields are filled
    func toMistakeReport() -> MistakeReport? {
        guard let type = mistakeType else { return nil }
        return MistakeReport(
            skill: skill,
            mistakeType: type,
            athlete: athlete,
            stuntGroup: stuntGroup
        )
    }

    /// Returns a display name for the skill
    var skillName: String {
        skill.name ?? "Unknown Skill"  // ← FIXED: Direct property access instead of value(forKey:)
    }
}
