import Foundation

/// A service responsible for persisting and loading routine script data from a local store (UserDefaults).
final class RoutineScriptStoreService {
    private let store: RoutineScriptStore

    init(store: RoutineScriptStore = .shared) {
        self.store = store
    }

    /// Loads the stored sections for a given team, providing default sections if none exist.
    func loadStoredSections(for teamIdentifier: String, defaultCategories: [RoutineScriptCategory])
        -> [RoutineScriptSection]
    {
        let storedSections = store.loadSections(for: teamIdentifier)
        if storedSections.isEmpty {
            return Self.defaultSections(for: defaultCategories)
        } else {
            return storedSections.ensuringCategories(defaultCategories.map(\.name))
        }
    }

    /// Loads the stored difficulty categories for a given team, providing a default template if none exist.
    func loadStoredDifficultyCategories(for teamIdentifier: String)
        -> [RoutineDifficultyCategoryPlan]
    {
        let storedCategories = store.loadDifficultyCategories(for: teamIdentifier)
        if storedCategories.isEmpty {
            return UnitedDifficultyTemplate.defaultCategories()
        } else {
            return migrateAndSort(storedCategories)
        }
    }

    /// Saves the script sections to the local store.
    func save(sections: [RoutineScriptSection], for teamIdentifier: String) {
        store.save(sections, for: teamIdentifier)
    }

    /// Saves the difficulty categories to the local store.
    func save(categories: [RoutineDifficultyCategoryPlan], for teamIdentifier: String) {
        store.saveDifficultyCategories(categories, for: teamIdentifier)
    }

    // MARK: - Private Helpers

    private static let skillGroupCategoryTypes: Set<RoutineDifficultyCategoryType> = [
        .stunts, .tosses, .pyramid, .standingTumbling, .runningTumbling, .jumps,
    ]

    private func migrateAndSort(_ categories: [RoutineDifficultyCategoryPlan])
        -> [RoutineDifficultyCategoryPlan]
    {
        let migrated = categories.map { category -> RoutineDifficultyCategoryPlan in
            if Self.skillGroupCategoryTypes.contains(category.type) {
                // If already using skillGroups, no migration needed for this item.
                if !category.skillGroups.isEmpty { return category }

                var skillGroups: [SkillGroupEntry] = category.skillSlots.map {
                    SkillGroupEntry(skillName: $0.skillName, participantCount: 0)
                }

                let minEntries: Int
                switch category.type {
                case .stunts, .pyramid: minEntries = 4
                case .tosses, .standingTumbling, .runningTumbling, .jumps: minEntries = 2
                }

                while skillGroups.count < minEntries {
                    skillGroups.append(SkillGroupEntry(skillName: "", participantCount: 0))
                }

                return RoutineDifficultyCategoryPlan(
                    id: category.id, type: category.type, overview: category.overview,
                    skillSlots: category.skillSlots,
                    participationDriver: category.participationDriver, notes: category.notes,
                    skillGroups: skillGroups
                )
            }
            return category
        }

        return migrated.sorted { lhs, rhs in
            let lhsIndex =
                RoutineDifficultyCategoryType.allCases.firstIndex(of: lhs.type) ?? Int.max
            let rhsIndex =
                RoutineDifficultyCategoryType.allCases.firstIndex(of: rhs.type) ?? Int.max
            return lhsIndex < rhsIndex
        }
    }

    private static func defaultSections(for categories: [RoutineScriptCategory])
        -> [RoutineScriptSection]
    {
        let emptyCounts = categories.reduce(into: [:]) { result, category in
            result[category.name] = 0
        }

        return SkillSectionService.commonSections.map { title in
            RoutineScriptSection(title: title, counts: emptyCounts)
        }
    }
}
