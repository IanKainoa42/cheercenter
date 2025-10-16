import CoreData
import Foundation

/// Simple service for category management operations
class CategoryService {
    static let shared = CategoryService()
    
    private init() {}
    
    /// Get all categories sorted by display order
    func getAllCategories() -> [NSManagedObject] {
        let context = PersistenceController.shared.container.viewContext
        let request: NSFetchRequest<NSManagedObject> = NSFetchRequest(entityName: "Category")
        request.sortDescriptors = [NSSortDescriptor(key: "displayOrder", ascending: true)]
        return (try? context.fetch(request)) ?? []
    }
}
