import CoreData
import Foundation
import SwiftUI

@MainActor
class RoutineViewModel: BaseViewModelImpl {
    @Published var showingAddRoutine = false
    
    private let skillService = SkillManagementService()
    
    override init(coreDataService: BaseCoreDataService? = nil) {
        super.init(coreDataService: coreDataService)
    }
    
    // Temporary placeholder for CategoryService methods until the service is added to Xcode project
    private func getCategory(by name: String) -> NSManagedObject? {
        let request: NSFetchRequest<NSManagedObject> = NSFetchRequest(entityName: "Category")
        request.predicate = NSPredicate(format: "name == %@", name)
        return try? coreDataService.context.fetch(request).first
    }
    
    func addRoutine(to team: Team, sections: [String] = ["Opening"], categories: [String] = []) async {
        // Check if team already has a routine (USASF rule: one routine per team)
        if team.value(forKey: "routine") != nil {
            setError("Team already has a routine")
            return
        }
        
        await performCoreDataOperationAndSave(
            operation: { context in
                let routine = Routine(context: context)
                routine.id = UUID()
                routine.createdDate = Date()
                routine.team = context.object(with: team.objectID) as? Team

                // Add categories to the routine if specified
                for categoryName in categories {
                    if let category = self.getCategory(by: categoryName) {
                        let categories = routine.mutableSetValue(forKey: "categories")
                        categories.add(category)
                    }
                }

                // Sections are now created implicitly when skills are added
                // Just create the routine with the specified sections ready for skills
                return routine
            },
            onSuccess: { (_: Routine) in
                self.showingAddRoutine = false
            }
        )
    }
    
    func deleteRoutine(_ routine: Routine) async {
        await performCoreDataOperationAndSave(
            operation: { context in
                let routineInContext = context.object(with: routine.objectID)
                context.delete(routineInContext)
                return ()
            }
        )
    }
    
    // MARK: - Section Management (now using metadata)
    
    func addSection(to routine: Routine, name: String) {
        // Sections are created implicitly when skills are added
        // This method exists for API compatibility
        skillService.createSection(named: name, in: routine)
    }
    
    func deleteSection(named sectionName: String, in routine: Routine) {
        skillService.deleteSection(named: sectionName, in: routine)
    }
    
    func reorderSections(in routine: Routine, newOrder: [String]) {
        skillService.reorderSections(in: routine, newOrder: newOrder)
    }
    
    // MARK: - Category Management
    
    /// Get all categories for a routine
    func getCategoriesForRoutine(_ routine: Routine) -> [NSManagedObject] {
        let categories = routine.mutableSetValue(forKey: "categories")
        return categories.allObjects as? [NSManagedObject] ?? []
    }
    
    /// Add a category to a routine
    func addCategoryToRoutine(_ category: NSManagedObject, routine: Routine) {
        // CategoryService.shared.addCategoryToRoutine(category, routine: routine)
    }
    
    /// Remove a category from a routine
    func removeCategoryFromRoutine(_ category: NSManagedObject, routine: Routine) {
        // CategoryService.shared.removeCategoryFromRoutine(category, routine: routine)
    }
    
    /// Get all available categories
    func getAllCategories() -> [NSManagedObject] {
        let request: NSFetchRequest<NSManagedObject> = NSFetchRequest(entityName: "Category")
        request.sortDescriptors = [NSSortDescriptor(key: "displayOrder", ascending: true)]
        return (try? coreDataService.context.fetch(request)) ?? []
    }
    
    /// Get skills for a specific category in a routine
    func getSkillsForCategory(_ category: NSManagedObject, in routine: Routine) -> [Skill] {
        let allSkills = routine.skills?.allObjects as? [Skill] ?? []
        return allSkills.filter { skill in
            skill.category?.objectID == category.objectID
        }
    }
    
    // MARK: - Helper Methods
    
    func getRoutineTeam(_ routine: Routine) -> Team? {
        return routine.team
    }
    
    func getRoutineSections(_ routine: Routine) -> [String] {
        return skillService.getSectionNames(for: routine)
    }
    
    func getSkills(for sectionName: String, in routine: Routine) -> [Skill] {
        return skillService.getSkills(for: sectionName, in: routine)
    }
    
    // MARK: - Form Management
    
    override func resetForm() {
        super.resetForm()
        showingAddRoutine = false
    }
}
