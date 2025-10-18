import CoreData
import Foundation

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
    func getAllCategories() -> [NSManagedObject] {
        let request: NSFetchRequest<NSManagedObject> = NSFetchRequest(entityName: "Category")
        request.sortDescriptors = [NSSortDescriptor(key: "displayOrder", ascending: true)]
        return (try? viewContext.fetch(request)) ?? []
    }
    
    /// Get category by name
    func getCategory(by name: String) -> NSManagedObject? {
        let request: NSFetchRequest<NSManagedObject> = NSFetchRequest(entityName: "Category")
        request.predicate = NSPredicate(format: "name == %@", name)
        return try? viewContext.fetch(request).first
    }
    
    /// Get categories for a routine
    func getCategoriesForRoutine(_ routine: NSManagedObject) -> [NSManagedObject] {
        let categories = routine.mutableSetValue(forKey: "categories")
        return categories.allObjects as? [NSManagedObject] ?? []
    }
    
    /// Add category to routine
    func addCategoryToRoutine(_ category: NSManagedObject, routine: NSManagedObject) {
        let categories = routine.mutableSetValue(forKey: "categories")
        categories.add(category)
    }
    
    /// Remove category from routine
    func removeCategoryFromRoutine(_ category: NSManagedObject, routine: NSManagedObject) {
        let categories = routine.mutableSetValue(forKey: "categories")
        categories.remove(category)
    }
    
    /// Get skills for a specific category in a routine
    func getSkillsForCategory(_ category: NSManagedObject, in routine: NSManagedObject) -> [NSManagedObject] {
        guard let skills = routine.mutableSetValue(forKey: "skills").allObjects as? [NSManagedObject] else { return [] }
        return skills.filter { skill in
            skill.value(forKey: "category") as? NSManagedObject == category
        }
    }
}
