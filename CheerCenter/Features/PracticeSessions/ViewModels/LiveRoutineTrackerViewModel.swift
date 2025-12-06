import Combine
import CoreData
import Foundation

/// View model for live routine tracking
/// Manages partial mistakes with inline expandable forms
@MainActor
class LiveRoutineTrackerViewModel: ObservableObject {
    @Published var partialMistakes: [PartialMistakeReport] = []
    @Published var expandedSkillIDs: Set<NSManagedObjectID> = []

    // MARK: - Skill Tap Handling

    /// Called when a skill button is tapped
    /// Creates a partial mistake and expands the inline form
    func skillTapped(_ skill: Skill) {
        // Create partial mistake
        let partial = PartialMistakeReport(skill: skill)
        partialMistakes.append(partial)

        // Expand this skill
        expandedSkillIDs.insert(skill.objectID)
    }

    // MARK: - Expansion State

    /// Returns true if the skill's inline form is expanded
    func isSkillExpanded(_ skill: Skill) -> Bool {
        return expandedSkillIDs.contains(skill.objectID)
    }

    /// Returns the most recent mistake for this skill (the one being edited)
    func latestMistake(for skill: Skill) -> PartialMistakeReport? {
        return partialMistakes.last { $0.skill.objectID == skill.objectID }
    }

    /// Manually collapse a skill's form
    func collapseSkill(_ skill: Skill) {
        expandedSkillIDs.remove(skill.objectID)
    }

    // MARK: - Mistake Management

    /// Updates a mistake with details. Does NOT auto-collapse to allow partial entry.
    func updateMistake(
        _ mistake: PartialMistakeReport, type: PerformanceStatus?, athlete: Athlete?,
        group: StuntGroup?
    ) {
        if let index = partialMistakes.firstIndex(where: { $0.id == mistake.id }) {
            partialMistakes[index].mistakeType = type
            partialMistakes[index].athlete = athlete
            partialMistakes[index].stuntGroup = group
        }
    }

    /// Deletes a mistake and collapses the form if it was the last one for that skill
    func deleteMistake(_ mistake: PartialMistakeReport) {
        partialMistakes.removeAll { $0.id == mistake.id }

        // If this was the last mistake for this skill, collapse the form
        let hasOtherMistakes = partialMistakes.contains {
            $0.skill.objectID == mistake.skill.objectID
        }
        if !hasOtherMistakes {
            expandedSkillIDs.remove(mistake.skill.objectID)
        }
    }

    // MARK: - Completion

    /// Converts all mistakes to MistakeReports (skipping incomplete ones)
    func completedMistakes() -> [MistakeReport] {
        return partialMistakes.compactMap { $0.toMistakeReport() }
    }

    /// Returns ALL mistakes including incomplete ones (for logging)
    /// Incomplete mistakes will appear in log as "Details pending"
    func allMistakes() -> [PartialMistakeReport] {
        return partialMistakes
    }

    /// Returns count of mistakes for a specific skill
    func mistakeCount(for skill: Skill) -> Int {
        return partialMistakes.filter { $0.skill.objectID == skill.objectID }.count
    }
}
