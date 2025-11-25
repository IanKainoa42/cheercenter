//
//  RoutineViewModel.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import Combine
import CoreData
import Foundation

@MainActor
public final class RoutineViewModel: ObservableObject, BaseViewModel {
    @Published public var viewState = ViewState()
    @Published var showingAddRoutine = false

    // MARK: - Dependencies
    private let categoryService: CategoryService
    private let routineCRUDService: RoutineCRUDService  // New Dependency

    // MARK: - Initialization

    // Updated initializer
    init(
        coreDataService: BaseCoreDataService,
        categoryService: CategoryService,
        routineCRUDService: RoutineCRUDService
    ) {
        // Preserve initializer shape for DI compatibility. CoreData service is not used here.
        _ = coreDataService
        self.categoryService = categoryService
        self.routineCRUDService = routineCRUDService
    }

    // MARK: - Computed Properties

    // (no computed properties currently in use)

    // MARK: - Section/Category Logic

    // MARK: - Category Management

    // MARK: - Category Management

    /// Get all categories for a routine
    func getCategoriesForRoutine(_ routine: Routine) -> [Category] {
        categoryService.getCategoriesForRoutine(routine) as? [Category] ?? []
    }

    /// Add a category to a routine
    func addCategoryToRoutine(_ category: Category, routine: Routine) {
        categoryService.addCategoryToRoutine(category, routine: routine)
    }

    /// Remove a category from a routine
    func removeCategoryFromRoutine(_ category: Category, routine: Routine) {
        categoryService.removeCategoryFromRoutine(category, routine: routine)
    }

    /// Get all available categories
    func getAllCategories() -> [Category] {
        categoryService.getAllCategories() as? [Category] ?? []
    }

    /// Get skills for a specific category in a routine
    func getSkillsForCategory(_ category: Category, in routine: Routine)
        -> [Skill]
    {
        categoryService.getSkillsForCategory(category, in: routine) as? [Skill] ?? []
    }

    // MARK: - Helper Methods

    func getRoutineTeam(_ routine: Routine) -> Team? {
        routine.team
    }

    func getRoutineSections(_ routine: Routine) -> [String] {
        // Extract unique, non-empty section names from routine's skills
        guard let skills = routine.skills as? Set<Skill>, !skills.isEmpty else {
            return []
        }
        let uniqueSections = Set(
            skills.compactMap { $0.sectionName }.filter { !$0.isEmpty })
        return uniqueSections.sorted()
    }

    func getSkills(for sectionName: String, in routine: Routine) -> [Skill] {
        // Filter routine's skills by section and sort by name
        guard let skills = routine.skills as? Set<Skill>, !skills.isEmpty else {
            return []
        }
        let filtered = skills.filter { $0.sectionName == sectionName }
        return filtered.sorted { lhs, rhs in
            let lhsName = lhs.name ?? ""
            let rhsName = rhs.name ?? ""
            return lhsName < rhsName
        }
    }

    // MARK: - Form Management

    func resetRoutineForm() {
        viewState.clearError()
        viewState.setLoading(false)
        showingAddRoutine = false
    }

    func addRoutine(to team: Team, initialSections: Set<String> = []) async {
        viewState.setLoading(true)
        do {
            // Delegate creation to the new service
            try await routineCRUDService.createRoutine(for: team, initialSections: initialSections)
        } catch {
            viewState.setError("Failed to create routine: \(error.localizedDescription)")
        }
        // Explicitly end loading state after attempting creation
        viewState.setLoading(false)
    }
}
