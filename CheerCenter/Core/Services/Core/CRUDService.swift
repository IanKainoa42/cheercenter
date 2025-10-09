//
//  CRUDService.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation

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
            throw NSError(domain: "CRUDService", code: 1_001, userInfo: [NSLocalizedDescriptionKey: "Entity \(entityName) not found"])
        }
        
        let object = EntityType(entity: entity, insertInto: context)
        // Don't save immediately - let caller set required fields first
        return object
    }
    
    func fetch(predicate: NSPredicate?, sortDescriptors: [NSSortDescriptor]?) throws -> [EntityType] {
        let request = EntityType.fetchRequest()
        request.predicate = predicate
        request.sortDescriptors = sortDescriptors
        return try context.fetch(request) as? [EntityType] ?? []
    }
    
    func fetchFirst(predicate: NSPredicate?) throws -> EntityType? {
        let request = EntityType.fetchRequest()
        request.predicate = predicate
        request.fetchLimit = 1
        return try context.fetch(request).first as? EntityType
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
