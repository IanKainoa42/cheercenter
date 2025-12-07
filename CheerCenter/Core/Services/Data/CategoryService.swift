import CoreData

/// Centralized service for category management operations
@MainActor
class CategoryService {
    static let shared = CategoryService()

    private var viewContext: NSManagedObjectContext {
        PersistenceController.shared.container.viewContext
    }

    private init() {}

    // MARK: - Category Operations

    /// Get all available categories
    func getAllCategories() -> [Category] {
        let request: NSFetchRequest<Category> = Category.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "displayOrder", ascending: true)]
        return (try? viewContext.fetch(request)) ?? []
    }

    /// Get category by name
    func getCategory(by name: String) -> Category? {
        let request: NSFetchRequest<Category> = Category.fetchRequest()
        request.predicate = NSPredicate(format: "name == %@", name)
        return try? viewContext.fetch(request).first
    }

    /// Get categories for a routine
    func getCategoriesForRoutine(_ routine: Routine) -> [Category] {
        routine.categories?.allObjects as? [Category] ?? []
    }

    /// Add category to routine
    func addCategoryToRoutine(_ category: Category, routine: Routine) {
        routine.addToCategories(category)
    }

    /// Remove category from routine
    func removeCategoryFromRoutine(_ category: Category, routine: Routine) {
        routine.removeFromCategories(category)
    }

    /// Get skills for a specific category in a routine
    func getSkillsForCategory(_ category: Category, in routine: Routine) -> [Skill] {
        guard let skills = routine.skills?.allObjects as? [Skill] else { return [] }
        return skills.filter { skill in
            skill.category == category
        }
    }
}
