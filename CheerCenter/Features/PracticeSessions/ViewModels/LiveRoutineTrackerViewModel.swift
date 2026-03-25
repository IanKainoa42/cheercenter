import CheerRulesKit
import Combine
import CoreData
import Foundation

/// View model for live routine tracking
/// Manages partial mistakes with inline expandable forms.
/// Supports updating mistake details including type, athlete, group, and skill.
@MainActor
class LiveRoutineTrackerViewModel: ObservableObject {
    @Published var partialMistakes: [PartialMistakeReport] = [] {
        didSet {
            recalculateMistakeCounts()
        }
    }

    /// Cached count of mistakes per skill to avoid O(N) filtering in the view loop
    // swiftlint:disable:next nsmanagedobjectid
    private var mistakeCounts: [NSManagedObjectID: Int] = [:]

    /// Cached latest mistake per skill to avoid O(N) search in the view loop
    // swiftlint:disable:next nsmanagedobjectid
    private var latestMistakesCache: [NSManagedObjectID: PartialMistakeReport] = [:]

    // swiftlint:disable:next nsmanagedobjectid
    @Published var expandedSkillIDs: Set<NSManagedObjectID> = []

    // MARK: - Skill Tap Handling

    /// Called when a skill button is tapped
    /// Creates a partial mistake and expands the inline form
    func skillTapped(_ skill: Skill) {
        // Create partial mistake with skill
        let partial = PartialMistakeReport(skill: skill)
        partialMistakes.append(partial)

        // Expand this skill
        expandedSkillIDs.insert(skill.objectID)
    }
    
    /// Creates a generic mistake without a skill (for quick entry)
    func addGenericMistake(type: PerformanceStatus) {
        let partial = PartialMistakeReport(mistakeType: type)
        partialMistakes.append(partial)
    }

    // MARK: - Expansion State

    /// Returns true if the skill's inline form is expanded
    func isSkillExpanded(_ skill: Skill) -> Bool {
        expandedSkillIDs.contains(skill.objectID)
    }

    /// Returns the most recent mistake for this skill (the one being edited)
    func latestMistake(for skill: Skill) -> PartialMistakeReport? {
        latestMistakesCache[skill.objectID]
    }

    /// Manually collapse a skill's form
    func collapseSkill(_ skill: Skill) {
        expandedSkillIDs.remove(skill.objectID)
    }

    // MARK: - Mistake Management

    /// Updates a mistake with details. Does NOT auto-collapse to allow partial entry.
    func updateMistake(
        _ mistake: PartialMistakeReport, type: PerformanceStatus?, athlete: Athlete?,
        group: StuntGroup?, skill: Skill? = nil
    ) {
        if let index = partialMistakes.firstIndex(where: { $0.id == mistake.id }) {
            partialMistakes[index].mistakeType = type
            partialMistakes[index].athlete = athlete
            partialMistakes[index].stuntGroup = group
            if let skill = skill {
                partialMistakes[index].skill = skill
            }
        }
    }

    /// Deletes a mistake and collapses the form if it was the last one for that skill
    func deleteMistake(_ mistake: PartialMistakeReport) {
        partialMistakes.removeAll { $0.id == mistake.id }

        // If this was the last mistake for this skill, collapse the form
        if let mistakeSkill = mistake.skill {
            if mistakeCount(for: mistakeSkill) == 0 {
                expandedSkillIDs.remove(mistakeSkill.objectID)
            }
        }
    }

    // MARK: - Completion

    /// Converts all mistakes to MistakeReports (skipping incomplete ones)
    func completedMistakes() -> [MistakeReport] {
        partialMistakes.compactMap { $0.toMistakeReport() }
    }

    /// Returns ALL mistakes including incomplete ones (for logging)
    /// Incomplete mistakes will appear in log as "Details pending"
    func allMistakes() -> [PartialMistakeReport] {
        partialMistakes
    }

    /// Returns count of mistakes for a specific skill
    func mistakeCount(for skill: Skill) -> Int {
        mistakeCounts[skill.objectID] ?? 0
    }

    // MARK: - Helpers

    private func recalculateMistakeCounts() {
        // swiftlint:disable:next nsmanagedobjectid
        var counts: [NSManagedObjectID: Int] = [:]
        // swiftlint:disable:next nsmanagedobjectid
        var latest: [NSManagedObjectID: PartialMistakeReport] = [:]

        for mistake in partialMistakes {
            if let skillID = mistake.skill?.objectID {
                counts[skillID, default: 0] += 1
                // Update latest mistake for this skill (overwrites previous ones, so last one wins)
                latest[skillID] = mistake
            }
        }
        mistakeCounts = counts
        latestMistakesCache = latest
    }
}
