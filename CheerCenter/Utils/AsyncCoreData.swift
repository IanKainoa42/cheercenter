import Foundation
import CoreData

// MARK: - Error Constants
private enum AsyncCoreDataError {
    static let domain = "AsyncCoreDataService"
    
    enum Code: Int {
        case entityNotFound = 1001
        case relationshipNotFound = 1002
        case invalidParameter = 1003
    }
}

// MARK: - Async Core Data Operations
extension NSManagedObjectContext {
    
    /// Perform a Core Data operation asynchronously
    func performAsync<T>(_ operation: @escaping () throws -> T) async throws -> T {
        return try await withCheckedThrowingContinuation { continuation in
            perform {
                do {
                    let result = try operation()
                    continuation.resume(returning: result)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    /// Save changes asynchronously
    func saveAsync() async throws {
        try await performAsync {
            try self.save()
        }
    }
    
    /// Fetch objects asynchronously
    func fetchAsync<T: NSManagedObject>(_ request: NSFetchRequest<T>) async throws -> [T] {
        return try await performAsync {
            try self.fetch(request)
        }
    }
    
    /// Fetch first object asynchronously
    func fetchFirstAsync<T: NSManagedObject>(_ request: NSFetchRequest<T>) async throws -> T? {
        return try await performAsync {
            try self.fetch(request).first
        }
    }
    
    /// Count objects asynchronously
    func countAsync<T: NSManagedObject>(for request: NSFetchRequest<T>) async throws -> Int {
        return try await performAsync {
            try self.count(for: request)
        }
    }
}



// MARK: - Async Core Data Service Protocol

/// Protocol defining async Core Data operations for service classes.
/// Provides a consistent interface for performing Core Data operations
/// asynchronously with proper error handling and context management.
protocol AsyncCoreDataServiceProtocol: AnyObject {
    /// The managed object context for Core Data operations
    var context: NSManagedObjectContext { get }
    
    /// Save changes to the context asynchronously
    /// - Throws: Core Data save errors
    func saveAsync() async throws
    
    /// Rollback changes in the context asynchronously
    func rollbackAsync() async
    
    /// Refresh a managed object asynchronously
    /// - Parameter object: The managed object to refresh
    func refreshAsync<T: NSManagedObject>(_ object: T) async
}

// MARK: - Async CRUD Operations
extension AsyncCoreDataServiceProtocol {
    
    /// Save changes to the context asynchronously
    func saveAsync() async throws {
        try await context.saveAsync()
    }
    
    /// Rollback changes in the context asynchronously
    func rollbackAsync() async {
        await context.performAsync {
            do {
                self.context.rollback()
            } catch {
                // rollback() typically doesn't throw, but handle it gracefully
                print("Warning: Context rollback failed: \(error.localizedDescription)")
            }
        }
    }
    
    /// Refresh a managed object asynchronously
    func refreshAsync<T: NSManagedObject>(_ object: T) async {
        await context.performAsync {
            do {
                self.context.refresh(object, mergeChanges: true)
            } catch {
                // refresh() typically doesn't throw, but handle it gracefully
                print("Warning: Object refresh failed: \(error.localizedDescription)")
            }
        }
    }
    
    /// Create a new managed object asynchronously
    /// - Parameter type: The type of managed object to create
    /// - Returns: The newly created managed object
    /// - Throws: Core Data creation errors
    func createAsync<T: NSManagedObject>(_ type: T.Type) async throws -> T {
        return try await context.performAsync {
            T(context: self.context)
        }
    }
    
    /// Fetch managed objects asynchronously
    /// - Parameters:
    ///   - type: The type of managed object to fetch
    ///   - predicate: Optional predicate to filter results
    ///   - sortDescriptors: Optional sort descriptors for ordering
    ///   - limit: Optional limit on number of results
    /// - Returns: Array of fetched managed objects
    /// - Throws: Core Data fetch errors or entity validation errors
    func fetchAsync<T: NSManagedObject>(
        _ type: T.Type,
        predicate: NSPredicate? = nil,
        sortDescriptors: [NSSortDescriptor]? = nil,
        limit: Int? = nil
    ) async throws -> [T] {
        guard let entityName = T.entity().name else {
            throw NSError(
                domain: AsyncCoreDataError.domain,
                code: AsyncCoreDataError.Code.entityNotFound.rawValue,
                userInfo: [NSLocalizedDescriptionKey: "Entity not found for type \(type)"]
            )
        }
        
        let request = CoreDataRequestBuilder.create<T>(
            entityName: entityName,
            predicate: predicate ?? NSPredicate(value: true),
            sortDescriptors: sortDescriptors ?? [],
            fetchLimit: limit ?? 0
        )
        
        return try await context.fetchAsync(request)
    }
    
    /// Fetch the first managed object asynchronously
    /// - Parameters:
    ///   - type: The type of managed object to fetch
    ///   - predicate: Optional predicate to filter results
    ///   - sortDescriptors: Optional sort descriptors for ordering
    /// - Returns: The first matching managed object, or nil if none found
    /// - Throws: Core Data fetch errors or entity validation errors
    func fetchFirstAsync<T: NSManagedObject>(
        _ type: T.Type,
        predicate: NSPredicate? = nil,
        sortDescriptors: [NSSortDescriptor]? = nil
    ) async throws -> T? {
        guard let entityName = T.entity().name else {
            throw NSError(
                domain: AsyncCoreDataError.domain,
                code: AsyncCoreDataError.Code.entityNotFound.rawValue,
                userInfo: [NSLocalizedDescriptionKey: "Entity not found for type \(type)"]
            )
        }
        
        let request = CoreDataRequestBuilder.create<T>(
            entityName: entityName,
            predicate: predicate ?? NSPredicate(value: true),
            sortDescriptors: sortDescriptors ?? [],
            fetchLimit: 1
        )
        
        return try await context.fetchFirstAsync(request)
    }
    
    /// Delete a managed object asynchronously
    /// - Parameter object: The managed object to delete
    /// - Throws: Core Data deletion errors
    func deleteAsync<T: NSManagedObject>(_ object: T) async throws {
        try await context.performAsync {
            self.context.delete(object)
        }
    }
    
    /// Delete all managed objects of a type asynchronously
    /// - Parameters:
    ///   - type: The type of managed objects to delete
    ///   - predicate: Optional predicate to filter which objects to delete
    /// - Throws: Core Data deletion errors or entity validation errors
    func deleteAllAsync<T: NSManagedObject>(
        _ type: T.Type,
        predicate: NSPredicate? = nil
    ) async throws {
        try await context.performAsync {
            guard let entityName = T.entity().name else {
                throw NSError(
                    domain: AsyncCoreDataError.domain,
                    code: AsyncCoreDataError.Code.entityNotFound.rawValue,
                    userInfo: [NSLocalizedDescriptionKey: "Entity not found for type \(type)"]
                )
            }
            
            let request = NSFetchRequest<NSFetchRequestResult>(entityName: entityName)
            request.predicate = predicate ?? NSPredicate(value: true)
            
            let deleteRequest = NSBatchDeleteRequest(fetchRequest: request)
            try self.context.execute(deleteRequest)
        }
    }
    
    /// Count managed objects asynchronously
    /// - Parameters:
    ///   - type: The type of managed objects to count
    ///   - predicate: Optional predicate to filter which objects to count
    /// - Returns: The count of matching objects
    /// - Throws: Core Data count errors or entity validation errors
    func countAsync<T: NSManagedObject>(
        _ type: T.Type,
        predicate: NSPredicate? = nil
    ) async throws -> Int {
        guard let entityName = T.entity().name else {
            throw NSError(
                domain: AsyncCoreDataError.domain,
                code: AsyncCoreDataError.Code.entityNotFound.rawValue,
                userInfo: [NSLocalizedDescriptionKey: "Entity not found for type \(type)"]
            )
        }
        
        let request = NSFetchRequest<T>(entityName: entityName)
        request.predicate = predicate ?? NSPredicate(value: true)
        request.resultType = .countResultType
        
        return try await context.countAsync(for: request)
    }
}

// MARK: - Async Batch Operations
extension AsyncCoreDataServiceProtocol {
    
    /// Insert multiple managed objects asynchronously
    /// - Parameters:
    ///   - type: The type of managed objects to create
    ///   - count: Number of objects to create (must be > 0)
    ///   - configuration: Closure to configure each created object
    /// - Throws: Core Data creation errors or validation errors
    func batchInsertAsync<T: NSManagedObject>(
        _ type: T.Type,
        count: Int,
        configuration: @escaping (T, Int) -> Void
    ) async throws {
        guard count > 0 else {
            throw NSError(
                domain: AsyncCoreDataError.domain,
                code: AsyncCoreDataError.Code.invalidParameter.rawValue,
                userInfo: [NSLocalizedDescriptionKey: "Count must be greater than 0"]
            )
        }
        
        try await context.performAsync {
            // Validate entity exists
            guard T.entity().name != nil else {
                throw NSError(
                    domain: AsyncCoreDataError.domain,
                    code: AsyncCoreDataError.Code.entityNotFound.rawValue,
                    userInfo: [NSLocalizedDescriptionKey: "Entity not found for type \(type)"]
                )
            }
            
            // Create objects individually for simplicity and reliability
            // NSBatchInsertRequest requires complex dictionary conversion
            // which is error-prone and not suitable for all entity types
            for i in 0..<count {
                let object = T(context: self.context)
                configuration(object, i)
            }
        }
    }
    
    /// Update multiple managed objects asynchronously
    /// - Parameters:
    ///   - type: The type of managed objects to update
    ///   - predicate: Predicate to filter which objects to update
    ///   - update: Closure to update each matching object
    /// - Throws: Core Data update errors or entity validation errors
    func batchUpdateAsync<T: NSManagedObject>(
        _ type: T.Type,
        predicate: NSPredicate,
        update: @escaping (T) -> Void
    ) async throws {
        try await context.performAsync {
            guard let entityName = T.entity().name else {
                throw NSError(
                    domain: AsyncCoreDataError.domain,
                    code: AsyncCoreDataError.Code.entityNotFound.rawValue,
                    userInfo: [NSLocalizedDescriptionKey: "Entity not found for type \(type)"]
                )
            }
            
            let request = NSFetchRequest<T>(entityName: entityName)
            request.predicate = predicate
            
            let objects = try self.context.fetch(request)
            for object in objects {
                update(object)
            }
        }
    }
}

// MARK: - Async Relationship Operations
extension AsyncCoreDataServiceProtocol {
    
    /// Add an object to a relationship asynchronously
    /// - Parameters:
    ///   - object: The source object
    ///   - relationship: The name of the relationship
    ///   - relatedObject: The object to add to the relationship
    /// - Throws: Core Data relationship errors or validation errors
    func addToRelationshipAsync<T: NSManagedObject, R: NSManagedObject>(
        _ object: T,
        relationship: String,
        relatedObject: R
    ) async throws {
        try await context.performAsync {
            // Validate input parameters
            guard !relationship.isEmpty else {
                throw NSError(
                    domain: AsyncCoreDataError.domain,
                    code: AsyncCoreDataError.Code.invalidParameter.rawValue,
                    userInfo: [NSLocalizedDescriptionKey: "Relationship name cannot be empty"]
                )
            }
            
            // Validate that the relationship exists
            guard let entityDescription = object.entity.relationshipsByName[relationship] else {
                throw NSError(
                    domain: AsyncCoreDataError.domain,
                    code: AsyncCoreDataError.Code.relationshipNotFound.rawValue,
                    userInfo: [NSLocalizedDescriptionKey: "Relationship '\(relationship)' not found on entity '\(object.entity.name ?? "Unknown")'"]
                )
            }
            
            // Validate relationship constraints
            if entityDescription.isToMany {
                let mutableSet = object.mutableSetValue(forKey: relationship)
                mutableSet.add(relatedObject)
            } else {
                object.setValue(relatedObject, forKey: relationship)
            }
        }
    }
    
    /// Remove an object from a relationship asynchronously
    /// - Parameters:
    ///   - object: The source object
    ///   - relationship: The name of the relationship
    ///   - relatedObject: The object to remove from the relationship
    /// - Throws: Core Data relationship errors or validation errors
    func removeFromRelationshipAsync<T: NSManagedObject, R: NSManagedObject>(
        _ object: T,
        relationship: String,
        relatedObject: R
    ) async throws {
        try await context.performAsync {
            // Validate input parameters
            guard !relationship.isEmpty else {
                throw NSError(
                    domain: AsyncCoreDataError.domain,
                    code: AsyncCoreDataError.Code.invalidParameter.rawValue,
                    userInfo: [NSLocalizedDescriptionKey: "Relationship name cannot be empty"]
                )
            }
            
            // Validate that the relationship exists
            guard let entityDescription = object.entity.relationshipsByName[relationship] else {
                throw NSError(
                    domain: AsyncCoreDataError.domain,
                    code: AsyncCoreDataError.Code.relationshipNotFound.rawValue,
                    userInfo: [NSLocalizedDescriptionKey: "Relationship '\(relationship)' not found on entity '\(object.entity.name ?? "Unknown")'"]
                )
            }
            
            // Validate relationship constraints
            if entityDescription.isToMany {
                let mutableSet = object.mutableSetValue(forKey: relationship)
                mutableSet.remove(relatedObject)
            } else {
                object.setValue(nil, forKey: relationship)
            }
        }
    }
}
