import CoreData

/// Centralized service for category management operations
class SkillCategoryService {
    static let shared = SkillCategoryService()

    private var context: NSManagedObjectContext {
        _context ?? PersistenceController.shared.container.viewContext
    }
    private let _context: NSManagedObjectContext?

    private convenience init() {
        self.init(context: nil)
    }

    init(context: NSManagedObjectContext?) {
        self._context = context
    }

    // MARK: - Category Operations

    /// Get all available categories
    func getAllCategories() -> [SkillCategory] {
        var result: [SkillCategory] = []
        context.performAndWait {
            let request: NSFetchRequest<SkillCategory> = SkillCategory.fetchRequest()
            request.sortDescriptors = [NSSortDescriptor(key: "displayOrder", ascending: true)]
            do {
                result = try self.context.fetch(request)
            } catch {
                AppLogger.error(
                    "Failed to fetch skill categories: \(error.localizedDescription)",
                    category: .coreData
                )
            }
        }
        return result
    }

    /// Get category by name
    func getCategory(by name: String) -> SkillCategory? {
        var result: SkillCategory?
        context.performAndWait {
            let request: NSFetchRequest<SkillCategory> = SkillCategory.fetchRequest()
            request.predicate = NSPredicate(format: "name == %@", name)
            do {
                result = try self.context.fetch(request).first
            } catch {
                AppLogger.error(
                    "Failed to fetch skill category '\(name)': \(error.localizedDescription)",
                    category: .coreData
                )
            }
        }
        return result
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
        // Optimization: Use NSFetchRequest if context is available to avoid faulting all skills
        if let context = routine.managedObjectContext {
            let request: NSFetchRequest<Skill> = Skill.fetchRequest()
            request.predicate = NSPredicate(format: "routine == %@ AND category == %@", routine, category)

            do {
                return try context.fetch(request)
            } catch {
                AppLogger.error("Failed to fetch skills for category: \(error.localizedDescription)", category: .coreData)
                return []
            }
        }

        // Fallback for temporary objects or nil context
        guard let skills = routine.skills?.allObjects as? [Skill] else { return [] }
        return skills.filter { skill in
            skill.category == category
        }
    }
}
