import CoreData

/// Centralized service for category management operations
@MainActor
class SkillCategoryService {
    static let shared = SkillCategoryService()

    private var viewContext: NSManagedObjectContext {
        PersistenceController.shared.container.viewContext
    }

    private init() {}

    // MARK: - Category Operations

    /// Get all available categories
    func getAllCategories() -> [SkillCategory] {
        let request: NSFetchRequest<SkillCategory> = SkillCategory.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "displayOrder", ascending: true)]
        return (try? viewContext.fetch(request)) ?? []
    }

    /// Get category by name
    func getCategory(by name: String) -> SkillCategory? {
        let request: NSFetchRequest<SkillCategory> = SkillCategory.fetchRequest()
        request.predicate = NSPredicate(format: "name == %@", name)
        return try? viewContext.fetch(request).first
    }

    /// Get categories for a routine
    func getCategoriesForRoutine(_ routine: Routine) -> [SkillCategory] {
        routine.categories?.allObjects as? [SkillCategory] ?? []
    }

    /// Add category to routine
    func addCategoryToRoutine(_ category: SkillCategory, routine: Routine) {
        routine.addToCategories(category)
    }

    /// Remove category from routine
    func removeCategoryFromRoutine(_ category: SkillCategory, routine: Routine) {
        routine.removeFromCategories(category)
    }

    /// Get skills for a specific category in a routine
    func getSkillsForCategory(_ category: SkillCategory, in routine: Routine) -> [Skill] {
        guard let skills = routine.skills?.allObjects as? [Skill] else { return [] }
        return skills.filter { skill in
            skill.category == category
        }
    }
}
