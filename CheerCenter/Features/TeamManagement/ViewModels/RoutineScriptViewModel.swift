import Combine
import CoreData
import Foundation
import SwiftUI

// MARK: - Category Metadata

/// Wrapper around RoutineDifficultyCategoryType that provides UI-specific metadata
/// Consolidates category information to avoid duplication with RoutineDifficultyCategoryType+Display
struct RoutineScriptCategory: Identifiable {
    let type: CheerCenter.RoutineDifficultyCategoryType

    var id: String { type.id }

    /// Display name for the category (matches RoutineDifficultyCategoryType.displayName)
    var name: String { type.displayName }

    /// Short name for compact displays
    var shortName: String {
        switch type {
        case .runningTumbling:
            return "RT"
        case .standingTumbling:
            return "ST"
        default:
            return type.displayName
        }
    }

    /// SF Symbol name for the category icon
    var symbolName: String { type.iconName }

    /// Accent color for the category
    var accentColor: Color { type.accentColor }

    init(type: RoutineDifficultyCategoryType) {
        self.type = type
    }

    /// Default set of categories that mirrors the user's tab sketch.
    /// Uses all available RoutineDifficultyCategoryType cases to ensure consistency.
    static let defaultSet: [RoutineScriptCategory] =
        RoutineDifficultyCategoryType.allCases.map { RoutineScriptCategory(type: $0) }
}

struct RoutineScriptCategoryTotal: Identifiable {
    let category: RoutineScriptCategory
    let total: Int

    var id: String { category.id }
}

// MARK: - View Model

@MainActor
final class RoutineScriptViewModel: ObservableObject {
    @Published var sections: [RoutineScriptSection] {
        didSet { persistAndSync() }
    }
    @Published var difficultyCategories: [RoutineDifficultyCategoryPlan] {
        didSet { persistAndSync() }
    }

    let categories: [RoutineScriptCategory]
    let teamLevel: Int

    var totalsByCategory: [RoutineScriptCategoryTotal] {
        categories.map { category in
            // Calculate totals from difficulty categories (skill groups) instead of sections
            let categoryType = category.type
            let total =
                difficultyCategories
                .first { $0.type == categoryType }
                .map { difficultyCategory in
                    // Sum up group counts from skill groups
                    difficultyCategory.skillGroups.reduce(0) { $0 + $1.participantCount }
                } ?? 0

            return RoutineScriptCategoryTotal(category: category, total: total)
        }
    }

    var totalPlannedSkills: Int {
        // Calculate total from difficulty categories (skill groups) instead of sections
        difficultyCategories.reduce(0) { total, category in
            total + category.skillGroups.reduce(0) { $0 + $1.participantCount }
        }
    }

    private let storeService: RoutineScriptStoreService
    private let syncService: RoutineScriptSyncService
    private let teamIdentifier: String
    private let team: Team
    private let coreDataService: BaseCoreDataService
    private var isBootstrapping = false
    private var observationTask: Task<Void, Never>?

    init(
        team: Team,
        store: RoutineScriptStore = .shared,
        categories: [RoutineScriptCategory] = RoutineScriptCategory.defaultSet,
        coreDataService: BaseCoreDataService? = nil
    ) {
        self.isBootstrapping = true // Prevent didSet persistence during initialization
        self.categories = categories
        self.teamLevel = Int(team.level)
        self.sections = []
        self.difficultyCategories = []
        self.teamIdentifier = RoutineScriptViewModel.identifier(for: team)
        self.team = team

        let context =
            coreDataService?.context ?? team.managedObjectContext
            ?? PersistenceController.shared.container.viewContext
        let effectiveCoreDataService = coreDataService ?? BaseCoreDataService(context: context)
        self.coreDataService = effectiveCoreDataService

        self.storeService = RoutineScriptStoreService(store: store)
        self.syncService = RoutineScriptSyncService(
            team: team, coreDataService: effectiveCoreDataService, mainContext: context)

        loadInitialData()
        setupBindings()
    }

    deinit {
        observationTask?.cancel()
    }

    // MARK: - Section Management

    func addSection(after sectionID: UUID? = nil) {
        let newSection = RoutineScriptSection(
            title: defaultSectionTitle,
            counts: defaultCountsDictionary()
        )

        if let sectionID = sectionID, let index = sections.firstIndex(where: { $0.id == sectionID }) {
            sections.insert(newSection, at: index + 1)
        } else {
            sections.append(newSection)
        }
    }

    func removeSection(_ sectionID: UUID) {
        sections.removeAll { $0.id == sectionID }
    }

    func moveSectionUp(_ sectionID: UUID) {
        guard let index = sections.firstIndex(where: { $0.id == sectionID }), index > 0 else {
            return
        }
        sections.swapAt(index, index - 1)
    }

    func moveSectionDown(_ sectionID: UUID) {
        guard let index = sections.firstIndex(where: { $0.id == sectionID }),
            index < sections.count - 1
        else { return }
        sections.swapAt(index, index + 1)
    }

    /// Resets sections and difficulty categories to default values.
    /// Primarily used for testing. In production, users should manually adjust sections.
    func resetToDefaults() {
        sections = RoutineScriptViewModel.defaultSections(for: categories)
        difficultyCategories = UnitedDifficultyTemplate.defaultCategories()
    }

    /// Forces persistence of the current state.
    /// This is useful when nested property mutations don't trigger didSet on the array.
    func forcePersistence() {
        guard !isBootstrapping else { return }
        persistAndSync()
    }

    // MARK: - Private Helpers

    private func loadInitialData() {
        isBootstrapping = true
        sections = storeService.loadStoredSections(
            for: teamIdentifier, defaultCategories: categories)
        difficultyCategories = storeService.loadStoredDifficultyCategories(for: teamIdentifier)

        // If we have no sections (or just default empty ones) and no difficulty plan,
        // try to sync from Core Data to catch any pre-seeded data.
        let hasRealData = !sections.isEmpty && sections.contains { $0.totalCount > 0 }

        if !hasRealData && !TestConfig.kIsRunningTests {
            Task {
                // Keep isBootstrapping = true while syncing to prevent persistAndSync from overwriting Core Data
                await syncService.syncFromCoreData()
                self.isBootstrapping = false
            }
        } else {
            isBootstrapping = false
        }
    }

    private func setupBindings() {
        observationTask = Task { [weak self] in
            guard let self = self else { return }
            for await (updatedSections, updatedCategories) in self.syncService.scriptDidUpdate {
                guard !Task.isCancelled else { break }
                self.isBootstrapping = true
                self.sections = updatedSections
                self.difficultyCategories = updatedCategories
                self.isBootstrapping = false
            }
        }
    }

    private func persistAndSync() {
        guard !isBootstrapping else { return }
        storeService.save(sections: sections, for: teamIdentifier)
        storeService.save(categories: difficultyCategories, for: teamIdentifier)

        Task { [weak self] in
            guard let self else { return }
            _ = await syncService.syncToCoreData(
                sections: sections, categories: difficultyCategories)
        }
    }

    private func defaultCountsDictionary() -> [String: Int] {
        categories.reduce(into: [:]) { partialResult, category in
            partialResult[category.name] = 0
        }
    }

    private var defaultSectionTitle: String {
        let base = SkillSectionService.commonSections[
            sections.count % SkillSectionService.commonSections.count]
        return base
    }

    private static func defaultSections(for categories: [RoutineScriptCategory])
        -> [RoutineScriptSection] {
        let emptyCounts = categories.reduce(into: [:]) { result, category in
            result[category.name] = 0
        }

        return SkillSectionService.commonSections.map { title in
            RoutineScriptSection(title: title, counts: emptyCounts)
        }
    }

    static func identifier(for team: Team) -> String {
        if let explicitID = team.id?.uuidString {
            return explicitID
        }
        return team.objectID.uriRepresentation().absoluteString
    }
}
