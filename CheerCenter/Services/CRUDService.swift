import Foundation
import CoreData

/// Generic CRUD service implementation for Core Data entities
/// Provides standard Create, Read, Update, Delete operations for any managed object type
final class CRUDService<EntityType: NSManagedObject>: CRUDServiceProtocol {
    let context: NSManagedObjectContext
    
    init(context: NSManagedObjectContext) {
        self.context = context
    }
    
    // MARK: - DataServiceProtocol Implementation
    
    func save() throws {
        guard context.hasChanges else { return }
        try context.save()
    }
    
    func rollback() {
        context.rollback()
    }
    
    func refresh<T: NSManagedObject>(_ object: T) {
        context.refresh(object, mergeChanges: false)
    }
    
    // MARK: - CRUDServiceProtocol Implementation
    
    func create() throws -> EntityType {
        let entityName = String(describing: EntityType.self)
        guard let entity = NSEntityDescription.entity(forEntityName: entityName, in: context) else {
            throw NSError(domain: "CRUDService", code: 1001, userInfo: [NSLocalizedDescriptionKey: "Entity \(entityName) not found"])
        }
        
        let object = EntityType(entity: entity, insertInto: context)
        try save()
        return object
    }
    
    func fetch(predicate: NSPredicate?, sortDescriptors: [NSSortDescriptor]?) throws -> [EntityType] {
        let request: NSFetchRequest<EntityType> = EntityType.fetchRequest()
        request.predicate = predicate
        request.sortDescriptors = sortDescriptors
        return try context.fetch(request)
    }
    
    func fetchFirst(predicate: NSPredicate?) throws -> EntityType? {
        let request: NSFetchRequest<EntityType> = EntityType.fetchRequest()
        request.predicate = predicate
        request.fetchLimit = 1
        return try context.fetch(request).first
    }
    
    func delete(_ entity: EntityType) throws {
        context.delete(entity)
        try save()
    }
    
    func deleteAll(predicate: NSPredicate?) throws {
        let request: NSFetchRequest<NSFetchRequestResult> = EntityType.fetchRequest()
        request.predicate = predicate
        
        let deleteRequest = NSBatchDeleteRequest(fetchRequest: request)
        try context.execute(deleteRequest)
        try save()
    }
}
