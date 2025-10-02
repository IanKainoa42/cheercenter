import Foundation
import CoreData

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
    
    /// Perform a Core Data operation asynchronously and return a Result
    func performAsyncResult<T>(_ operation: @escaping () throws -> T) async -> Result<T, Error> {
        return await withCheckedContinuation { continuation in
            perform {
                do {
                    let result = try operation()
                    continuation.resume(returning: .success(result))
                } catch {
                    continuation.resume(returning: .failure(error))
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

// MARK: - Background Context Operations
extension BackgroundContextPool {
    
    /// Perform operation with background context asynchronously
    func performWithBackgroundContextAsync<T>(
        _ operation: @escaping (NSManagedObjectContext) throws -> T
    ) async throws -> T {
        return try await performWithBackgroundContext(operation: operation)
    }
    
    /// Perform operation with background context and return Result
    func performWithBackgroundContextResult<T>(
        _ operation: @escaping (NSManagedObjectContext) throws -> T
    ) async -> Result<T, Error> {
        do {
            let result = try await performWithBackgroundContext(operation: operation)
            return .success(result)
        } catch {
            return .failure(error)
        }
    }
}

// MARK: - Async Fetch Request Builder
class AsyncFetchRequestBuilder<T: NSManagedObject> {
    private var request: NSFetchRequest<T>
    
    init(entityName: String) {
        request = NSFetchRequest<T>(entityName: entityName)
    }
    
    func predicate(_ predicate: NSPredicate) -> AsyncFetchRequestBuilder {
        request.predicate = predicate
        return self
    }
    
    @discardableResult
    func sortDescriptors(_ sortDescriptors: [NSSortDescriptor]) -> AsyncFetchRequestBuilder {
        request.sortDescriptors = sortDescriptors
        return self
    }
    
    func fetchLimit(_ limit: Int) -> AsyncFetchRequestBuilder {
        request.fetchLimit = limit
        return self
    }
    
    func fetchBatchSize(_ batchSize: Int) -> AsyncFetchRequestBuilder {
        request.fetchBatchSize = batchSize
        return self
    }
    
    func relationshipKeyPathsForPrefetching(_ keyPaths: [String]) -> AsyncFetchRequestBuilder {
        request.relationshipKeyPathsForPrefetching = keyPaths
        return self
    }
    
    func propertiesToFetch(_ properties: [String]) -> AsyncFetchRequestBuilder {
        request.propertiesToFetch = properties
        return self
    }
    
    func resultType(_ resultType: NSFetchRequestResultType) -> AsyncFetchRequestBuilder {
        request.resultType = resultType
        return self
    }
    
    func build() -> NSFetchRequest<T> {
        return request
    }
}

// MARK: - Async Core Data Service Protocol
protocol AsyncCoreDataServiceProtocol: AnyObject {
    var context: NSManagedObjectContext { get }
    
    func saveAsync() async throws
    func rollbackAsync() async
    func refreshAsync<T: NSManagedObject>(_ object: T) async
}

// MARK: - Async CRUD Operations
extension AsyncCoreDataServiceProtocol {
    
    func createAsync<T: NSManagedObject>(_ type: T.Type) async throws -> T {
        return try await context.performAsync {
            T(context: self.context)
        }
    }
    
    func fetchAsync<T: NSManagedObject>(
        _ type: T.Type,
        predicate: NSPredicate? = nil,
        sortDescriptors: [NSSortDescriptor]? = nil,
        limit: Int? = nil
    ) async throws -> [T] {
        let request = AsyncFetchRequestBuilder<T>(entityName: String(describing: type))
            .predicate(predicate ?? NSPredicate(value: true))
        
        if let sortDescriptors = sortDescriptors {
            request.sortDescriptors(sortDescriptors)
        }
        
            if let limit = limit {
                _ = request.fetchLimit(limit)
            }
        
        return try await context.fetchAsync(request.build())
    }
    
    func fetchFirstAsync<T: NSManagedObject>(
        _ type: T.Type,
        predicate: NSPredicate? = nil,
        sortDescriptors: [NSSortDescriptor]? = nil
    ) async throws -> T? {
        let request = AsyncFetchRequestBuilder<T>(entityName: String(describing: type))
            .predicate(predicate ?? NSPredicate(value: true))
            .fetchLimit(1)
        
        if let sortDescriptors = sortDescriptors {
            request.sortDescriptors(sortDescriptors)
        }
        
        return try await context.fetchFirstAsync(request.build())
    }
    
    func deleteAsync<T: NSManagedObject>(_ object: T) async throws {
        try await context.performAsync {
            self.context.delete(object)
        }
    }
    
    func deleteAllAsync<T: NSManagedObject>(
        _ type: T.Type,
        predicate: NSPredicate? = nil
    ) async throws {
        try await context.performAsync {
            let request = NSFetchRequest<NSFetchRequestResult>(entityName: String(describing: type))
            request.predicate = predicate ?? NSPredicate(value: true)
            
            let deleteRequest = NSBatchDeleteRequest(fetchRequest: request)
            try self.context.execute(deleteRequest)
        }
    }
    
    func countAsync<T: NSManagedObject>(
        _ type: T.Type,
        predicate: NSPredicate? = nil
    ) async throws -> Int {
        let request = NSFetchRequest<T>(entityName: String(describing: type))
        request.predicate = predicate ?? NSPredicate(value: true)
        request.resultType = .countResultType
        
        return try await context.countAsync(for: request)
    }
}

// MARK: - Async Batch Operations
extension AsyncCoreDataServiceProtocol {
    
    func batchInsertAsync<T: NSManagedObject>(
        _ type: T.Type,
        count: Int,
        configuration: @escaping (T, Int) -> Void
    ) async throws {
        try await context.performAsync {
            for i in 0..<count {
                let object = T(context: self.context)
                configuration(object, i)
            }
        }
    }
    
    func batchUpdateAsync<T: NSManagedObject>(
        _ type: T.Type,
        predicate: NSPredicate,
        update: @escaping (T) -> Void
    ) async throws {
        try await context.performAsync {
            let request = NSFetchRequest<T>(entityName: String(describing: type))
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
    
    func addToRelationshipAsync<T: NSManagedObject, R: NSManagedObject>(
        _ object: T,
        relationship: String,
        relatedObject: R
    ) async throws {
        try await context.performAsync {
            let mutableSet = object.mutableSetValue(forKey: relationship)
            mutableSet.add(relatedObject)
        }
    }
    
    func removeFromRelationshipAsync<T: NSManagedObject, R: NSManagedObject>(
        _ object: T,
        relationship: String,
        relatedObject: R
    ) async throws {
        try await context.performAsync {
            let mutableSet = object.mutableSetValue(forKey: relationship)
            mutableSet.remove(relatedObject)
        }
    }
}
