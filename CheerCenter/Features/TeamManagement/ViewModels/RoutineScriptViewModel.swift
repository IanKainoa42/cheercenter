import CoreData
import Foundation
import SwiftUI

// MARK: - Category Metadata

struct RoutineScriptCategory: Identifiable, Equatable {
    let id: String
    let name: String
    let shortName: String
    let symbolName: String
    let accentColor: Color

    init(name: String, shortName: String, symbolName: String, accentColor: Color) {
        self.id = name
        self.name = name
        self.shortName = shortName
        self.symbolName = symbolName
        self.accentColor = accentColor
    }

    /// Default set of categories that mirrors the user's tab sketch.
    static let defaultSet: [RoutineScriptCategory] = [
        .init(name: "Stunts", shortName: "Stunts", symbolName: "figure.2.and.child.holdinghands", accentColor: .purple),
        .init(name: "Pyramid", shortName: "Pyramid", symbolName: "triangle", accentColor: .pink),
        .init(name: "Tosses", shortName: "Tosses", symbolName: "arrow.triangle.2.circlepath.camera", accentColor: .orange),
        .init(name: "Running Tumbling", shortName: "RT", symbolName: "hare.fill", accentColor: .teal),
        .init(name: "Standing Tumbling", shortName: "ST", symbolName: "figure.stand.line.dotted.figure.stand", accentColor: .blue),
        .init(name: "Jumps", shortName: "Jumps", symbolName: "arrow.up.right", accentColor: .cyan),
    ]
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
        didSet {
            persistSectionsIfNeeded()
        }
    }
    @Published var difficultyCategories: [RoutineDifficultyCategoryPlan] {
        didSet {
            persistDifficultyCategoriesIfNeeded()
        }
    }

    let categories: [RoutineScriptCategory]
    let teamLevel: Int

    var totalsByCategory: [RoutineScriptCategoryTotal] {
        categories.map { category in
            let sum = sections.reduce(0) { partial, section in
                partial + (section.counts[category.name] ?? 0)
            }
            return RoutineScriptCategoryTotal(category: category, total: sum)
        }
    }

    var totalPlannedSkills: Int {
        sections.reduce(0) { $0 + $1.totalCount }
    }

    private let store: RoutineScriptStore
    private let teamIdentifier: String
    private var isBootstrapping = false

    init(
        team: Team,
        store: RoutineScriptStore = .shared,
        categories: [RoutineScriptCategory] = RoutineScriptCategory.defaultSet
    ) {
        self.store = store
        self.categories = categories
        self.teamLevel = Int(team.level)
        self.sections = []
        self.difficultyCategories = []
        self.teamIdentifier = RoutineScriptViewModel.identifier(for: team)
        loadInitialData()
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
        guard let index = sections.firstIndex(where: { $0.id == sectionID }), index > 0 else { return }
        sections.swapAt(index, index - 1)
    }

    func moveSectionDown(_ sectionID: UUID) {
        guard let index = sections.firstIndex(where: { $0.id == sectionID }),
              index < sections.count - 1 else { return }
        sections.swapAt(index, index + 1)
    }

    func resetToDefaults() {
        sections = RoutineScriptViewModel.defaultSections(for: categories)
        difficultyCategories = UnitedDifficultyTemplate.defaultCategories()
    }

    // MARK: - Private Helpers

    private func loadInitialData() {
        isBootstrapping = true
        sections = loadStoredSections()
        difficultyCategories = loadStoredDifficultyCategories()
        isBootstrapping = false
    }

    private func loadStoredSections() -> [RoutineScriptSection] {
        let storedSections = store.loadSections(for: teamIdentifier)
        if storedSections.isEmpty {
            return RoutineScriptViewModel.defaultSections(for: categories)
        } else {
            return storedSections.ensuringCategories(categories.map(\.name))
        }
    }

    private func loadStoredDifficultyCategories() -> [RoutineDifficultyCategoryPlan] {
        let storedCategories = store.loadDifficultyCategories(for: teamIdentifier)
        if storedCategories.isEmpty {
            return UnitedDifficultyTemplate.defaultCategories()
        } else {
            // Migrate old categories to new structure
            let migratedCategories = storedCategories.map { category -> RoutineDifficultyCategoryPlan in
                // Handle stunts, tosses, pyramid, standing tumbling, running tumbling, and jumps - migrate to skillGroups
                if (category.type == .stunts || category.type == .tosses || category.type == .pyramid ||
                    category.type == .standingTumbling || category.type == .runningTumbling || category.type == .jumps) {
                    // Check if already using skillGroups
                    if !category.skillGroups.isEmpty {
                        return category
                    }
                    
                    // Migrate from old structures
                    var skillGroups: [SkillGroupEntry] = []
                    
                    // Try migrating from skillSlots
                    if !category.skillSlots.isEmpty {
                        for slot in category.skillSlots {
                            skillGroups.append(SkillGroupEntry(
                                skillName: slot.skillName,
                                groupCount: 0
                            ))
                        }
                    }
                    
                    // Ensure minimum entries based on category type
                    let minEntries: Int
                    switch category.type {
                    case .stunts:
                        minEntries = 4
                    case .tosses:
                        minEntries = 2
                    case .pyramid:
                        minEntries = 4
                    case .standingTumbling, .runningTumbling, .jumps:
                        minEntries = 2
                    }
                    
                    while skillGroups.count < minEntries {
                        skillGroups.append(SkillGroupEntry(skillName: "", groupCount: 0))
                    }
                    
                    return RoutineDifficultyCategoryPlan(
                        id: category.id,
                        type: category.type,
                        overview: category.overview,
                        skillSlots: [],
                        participationDriver: nil,
                        notes: category.notes,
                        skillGroups: skillGroups
                    )
                } else {
                    // Other categories, return as-is
                    return category
                }
            }
            
            return migratedCategories.sorted { lhs, rhs in
                RoutineDifficultyCategoryType.allCases.firstIndex(of: lhs.type) ?? 0 <
                RoutineDifficultyCategoryType.allCases.firstIndex(of: rhs.type) ?? 0
            }
        }
    }

    private func persistSectionsIfNeeded() {
        guard !isBootstrapping else { return }
        store.save(sections, for: teamIdentifier)
    }

    private func persistDifficultyCategoriesIfNeeded() {
        guard !isBootstrapping else { return }
        store.saveDifficultyCategories(difficultyCategories, for: teamIdentifier)
    }

    private func defaultCountsDictionary() -> [String: Int] {
        categories.reduce(into: [:]) { partialResult, category in
            partialResult[category.name] = 0
        }
    }

    private var defaultSectionTitle: String {
        let base = SkillSectionService.commonSections[sections.count % SkillSectionService.commonSections.count]
        return base
    }

    private static func defaultSections(for categories: [RoutineScriptCategory]) -> [RoutineScriptSection] {
        let emptyCounts = categories.reduce(into: [:]) { result, category in
            result[category.name] = 0
        }

        return SkillSectionService.commonSections.map { title in
            RoutineScriptSection(title: title, counts: emptyCounts)
        }
    }

    private static func identifier(for team: Team) -> String {
        if let explicitID = team.id?.uuidString {
            return explicitID
        }
        return team.objectID.uriRepresentation().absoluteString
    }
}

