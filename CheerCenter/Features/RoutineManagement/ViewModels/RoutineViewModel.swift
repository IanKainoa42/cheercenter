//
//  RoutineViewModel.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation
import Combine

@MainActor
final class RoutineViewModel: BaseViewModel {
    let viewState = ViewState()
    @Published var showingAddRoutine = false
    
    // MARK: - Dependencies
    private let categoryService: CategoryService
    private let routineCRUDService: RoutineCRUDService // New Dependency
    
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
    
    /// Get all categories for a routine
    func getCategoriesForRoutine(_ routine: NSManagedObject) -> [NSManagedObject] {
        categoryService.getCategoriesForRoutine(routine)
    }
    
    /// Add a category to a routine
    func addCategoryToRoutine(_ category: NSManagedObject, routine: NSManagedObject) {
        categoryService.addCategoryToRoutine(category, routine: routine)
    }
    
    /// Remove a category from a routine
    func removeCategoryFromRoutine(_ category: NSManagedObject, routine: NSManagedObject) {
        categoryService.removeCategoryFromRoutine(category, routine: routine)
    }
    
    /// Get all available categories
    func getAllCategories() -> [NSManagedObject] {
        categoryService.getAllCategories()
    }
    
    /// Get skills for a specific category in a routine
    func getSkillsForCategory(_ category: NSManagedObject, in routine: NSManagedObject) -> [NSManagedObject] {
        categoryService.getSkillsForCategory(category, in: routine)
    }
    
    // MARK: - Helper Methods
    
    func getRoutineTeam(_ routine: NSManagedObject) -> NSManagedObject? {
        routine.value(forKey: "team") as? NSManagedObject
    }
    
    func getRoutineSections(_ routine: NSManagedObject) -> [String] {
        // Extract unique, non-empty section names from routine's skills
        guard let skills = routine.value(forKey: "skills") as? Set<NSManagedObject>, !skills.isEmpty else {
            return []
        }
        let uniqueSections = Set(skills.compactMap { $0.value(forKey: "section") as? String }.filter { !$0.isEmpty })
        return uniqueSections.sorted()
    }
    
    func getSkills(for sectionName: String, in routine: NSManagedObject) -> [NSManagedObject] {
        // Filter routine's skills by section and sort by name
        guard let skills = routine.value(forKey: "skills") as? Set<NSManagedObject>, !skills.isEmpty else {
            return []
        }
        let filtered = skills.filter { ($0.value(forKey: "section") as? String) == sectionName }
        return filtered.sorted { lhs, rhs in
            let lhsName = lhs.value(forKey: "name") as? String ?? ""
            let rhsName = rhs.value(forKey: "name") as? String ?? ""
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
