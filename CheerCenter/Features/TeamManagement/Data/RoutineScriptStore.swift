import Foundation

/// A lightweight representation of the section planner rows that can be persisted in UserDefaults.
public struct RoutineScriptSection: Identifiable, Codable, Equatable {
    public var id: UUID
    public var title: String
    public var notes: String
    public var counts: [String: Int]

    public init(id: UUID = UUID(), title: String, notes: String = "", counts: [String: Int] = [:]) {
        self.id = id
        self.title = title
        self.notes = notes
        self.counts = counts
    }

    /// Aggregate the counts in the section.
    var totalCount: Int {
        counts.values.reduce(0, +)
    }
}

// MARK: - Normalization Helpers

extension Array where Element == RoutineScriptSection {
    /// Ensures every section contains entries for all provided category names.
    func ensuringCategories(_ categoryNames: [String]) -> [RoutineScriptSection] {
        map { section in
            var updated = section
            for name in categoryNames where updated.counts[name] == nil {
                updated.counts[name] = 0
            }
            return updated
        }
    }
}

// MARK: - Persistence Store

/// Persists scripted sections per team so coaches can sketch plans without touching Core Data.
final class RoutineScriptStore {
    static let shared = RoutineScriptStore()

    private let defaults: UserDefaults
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    private let keyPrefix = "routineScript."
    private let difficultyKeyPrefix = "routineScriptDifficulty."

    init(userDefaults: UserDefaults = .standard) {
        self.defaults = userDefaults
    }

    func loadSections(for teamIdentifier: String) -> [RoutineScriptSection] {
        let key = keyPrefix + teamIdentifier
        guard let data = defaults.data(forKey: key) else {
            return []
        }

        do {
            return try decoder.decode([RoutineScriptSection].self, from: data)
        } catch {
            AppLogger.error(
                "RoutineScriptStore: Failed decoding for \(teamIdentifier) - \(error.localizedDescription)",
                category: .coreData)
            return []
        }
    }

    func save(_ sections: [RoutineScriptSection], for teamIdentifier: String) {
        let key = keyPrefix + teamIdentifier
        do {
            let data = try encoder.encode(sections)
            defaults.set(data, forKey: key)
            // Synchronize to ensure data is written immediately
            defaults.synchronize()
        } catch {
            AppLogger.error(
                "RoutineScriptStore: Failed encoding for \(teamIdentifier) - \(error.localizedDescription)",
                category: .coreData)
            // In production, consider logging to a crash reporting service
        }
    }

    // MARK: - Difficulty Checklist Persistence

    func loadDifficultyCategories(for teamIdentifier: String) -> [RoutineDifficultyCategoryPlan] {
        let key = difficultyKeyPrefix + teamIdentifier
        guard let data = defaults.data(forKey: key) else {
            return []
        }

        do {
            return try decoder.decode([RoutineDifficultyCategoryPlan].self, from: data)
        } catch {
            AppLogger.error(
                "RoutineScriptStore: Failed decoding difficulty plan for \(teamIdentifier) - \(error.localizedDescription)",
                category: .coreData)
            return []
        }
    }

    func saveDifficultyCategories(
        _ categories: [RoutineDifficultyCategoryPlan], for teamIdentifier: String
    ) {
        let key = difficultyKeyPrefix + teamIdentifier
        do {
            let data = try encoder.encode(categories)
            defaults.set(data, forKey: key)
            defaults.synchronize()
        } catch {
            AppLogger.error(
                "RoutineScriptStore: Failed encoding difficulty plan for \(teamIdentifier) - \(error.localizedDescription)",
                category: .coreData)
        }
    }
}
