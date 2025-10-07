import Foundation
import CoreData

/// Service for managing skill categories in the Core Data model
class CategoryService {
    
    // MARK: - Core Data Context
    let context: NSManagedObjectContext
    
    // MARK: - Main Categories
    static let mainCategories = [
        "Stunt",
        "Pyramid", 
        "Toss",
        "Jump",
        "Standing Tumbling",
        "Running Tumbling"
    ]
    
    // MARK: - Singleton
    static let shared = CategoryService()
    
    private init() {
        // Use the shared persistence controller context
        // Note: This will work once the file is added to the Xcode project
        self.context = PersistenceController.shared.container.viewContext
        ensureMainCategoriesExist()
    }
    
    // MARK: - Public Methods
    
    /// Get all categories, creating main categories if they don't exist
    func getAllCategories() -> [NSManagedObject] {
        let request = NSFetchRequest<NSManagedObject>(entityName: "Category")
        request.sortDescriptors = [NSSortDescriptor(key: "displayOrder", ascending: true)]
        
        do {
            let categories = try context.fetch(request)
            if categories.isEmpty {
                createMainCategories()
                return getAllCategories() // Recursive call after creation
            }
            return categories
        } catch {
            print("Error fetching categories: \(error)")
            return []
        }
    }
    
    /// Get a category by name
    func getCategory(by name: String) -> NSManagedObject? {
        let request = NSFetchRequest<NSManagedObject>(entityName: "Category")
        request.predicate = NSPredicate(format: "name == %@", name)
        request.fetchLimit = 1
        
        do {
            return try context.fetch(request).first
        } catch {
            print("Error fetching category by name: \(error)")
            return nil
        }
    }
    
    /// Create a new category
    func createCategory(name: String, displayOrder: Int16 = 0, isMainCategory: Bool = false) -> NSManagedObject? {
        let category = NSEntityDescription.insertNewObject(forEntityName: "Category", into: context)
        category.setValue(UUID(), forKey: "id")
        category.setValue(name, forKey: "name")
        category.setValue(displayOrder, forKey: "displayOrder")
        category.setValue(isMainCategory, forKey: "isMainCategory")
        
        do {
            try context.save()
            return category
        } catch {
            print("Error creating category: \(error)")
            return nil
        }
    }
    
    /// Get categories for a specific routine
    func getCategoriesForRoutine(_ routine: NSManagedObject) -> [NSManagedObject] {
        guard let categories = routine.value(forKey: "categories") as? Set<NSManagedObject> else { return [] }
        return Array(categories).sorted { 
            ($0.value(forKey: "displayOrder") as? Int16 ?? 0) < ($1.value(forKey: "displayOrder") as? Int16 ?? 0)
        }
    }
    
    /// Get categories for a specific section
    func getCategoriesForSection(_ section: NSManagedObject) -> [NSManagedObject] {
        guard let categories = section.value(forKey: "categories") as? Set<NSManagedObject> else { return [] }
        return Array(categories).sorted { 
            ($0.value(forKey: "displayOrder") as? Int16 ?? 0) < ($1.value(forKey: "displayOrder") as? Int16 ?? 0)
        }
    }
    
    /// Add a category to a routine
    func addCategoryToRoutine(_ category: NSManagedObject, routine: NSManagedObject) {
        let mutableSet = routine.mutableSetValue(forKey: "categories")
        mutableSet.add(category)
        do {
            try context.save()
        } catch {
            print("Error adding category to routine: \(error)")
        }
    }
    
    /// Add a category to a section
    func addCategoryToSection(_ category: NSManagedObject, section: NSManagedObject) {
        let mutableSet = section.mutableSetValue(forKey: "categories")
        mutableSet.add(category)
        do {
            try context.save()
        } catch {
            print("Error adding category to section: \(error)")
        }
    }
    
    /// Remove a category from a routine
    func removeCategoryFromRoutine(_ category: NSManagedObject, routine: NSManagedObject) {
        let mutableSet = routine.mutableSetValue(forKey: "categories")
        mutableSet.remove(category)
        do {
            try context.save()
        } catch {
            print("Error removing category from routine: \(error)")
        }
    }
    
    /// Remove a category from a section
    func removeCategoryFromSection(_ category: NSManagedObject, section: NSManagedObject) {
        let mutableSet = section.mutableSetValue(forKey: "categories")
        mutableSet.remove(category)
        do {
            try context.save()
        } catch {
            print("Error removing category from section: \(error)")
        }
    }
    
    /// Get skills for a specific category
    func getSkillsForCategory(_ category: NSManagedObject) -> [NSManagedObject] {
        guard let skills = category.value(forKey: "skills") as? Set<NSManagedObject> else { return [] }
        return Array(skills).sorted { 
            ($0.value(forKey: "sectionOrder") as? Int16 ?? 0) < ($1.value(forKey: "sectionOrder") as? Int16 ?? 0)
        }
    }
    
    // MARK: - Private Methods
    
    /// Ensure main categories exist in the database
    private func ensureMainCategoriesExist() {
        let existingCategories = getAllCategories()
        let existingNames = Set(existingCategories.compactMap { $0.value(forKey: "name") as? String })
        
        for (index, categoryName) in Self.mainCategories.enumerated() {
            if !existingNames.contains(categoryName) {
                _ = createCategory(name: categoryName, displayOrder: Int16(index), isMainCategory: true)
            }
        }
    }
    
    /// Create all main categories
    private func createMainCategories() {
        for (index, categoryName) in Self.mainCategories.enumerated() {
            _ = createCategory(name: categoryName, displayOrder: Int16(index), isMainCategory: true)
        }
    }
}
