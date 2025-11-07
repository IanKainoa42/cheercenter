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

    let categories: [RoutineScriptCategory]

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
        self.sections = []
        self.teamIdentifier = RoutineScriptViewModel.identifier(for: team)
        loadSections()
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
    }

    // MARK: - Private Helpers

    private func loadSections() {
        isBootstrapping = true
        defer { isBootstrapping = false }

        let storedSections = store.loadSections(for: teamIdentifier)
        if storedSections.isEmpty {
            sections = RoutineScriptViewModel.defaultSections(for: categories)
        } else {
            sections = storedSections.ensuringCategories(categories.map(\.name))
        }
    }

    private func persistSectionsIfNeeded() {
        guard !isBootstrapping else { return }
        store.save(sections, for: teamIdentifier)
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
