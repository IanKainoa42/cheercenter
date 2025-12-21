//
//  BaseCoreDataService.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

@preconcurrency import CoreData

// MARK: - Supporting Types

/// Safe wrapper for non-Sendable Core Data fetch request parameters
struct FetchRequestData: @unchecked Sendable {
    let entityName: String
    let predicate: NSPredicate?
    let sortDescriptors: [NSSortDescriptor]
}

/// Safe wrapper for non-Sendable Core Data count request parameters
struct CountRequestData: @unchecked Sendable {
    let entityName: String
    let predicate: NSPredicate?
}

/// Base service that provides common Core Data operations and patterns
/// Handles CRUD operations, background processing, and error management
/// for all Core Data entities in the application.
///
/// Uses standard Core Data async/await patterns for background operations.
class BaseCoreDataService: ObservableObject, AsyncCoreDataServiceProtocol {
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    let context: NSManagedObjectContext
    
    // MARK: - Constants
    enum Constants {
        static let fetchBatchSize = 50
        static let defaultErrorDomain = "BaseCoreDataService"
    }
    
    enum ErrorCode: Int {
        case entityNotFound = 1_001
        case entityCreationFailed = 1_003
        case entityUpdateFailed = 1_004
        case entityNotFoundInContext = 1_005
        case contextSaveFailed = 1_006
    }
    
    init(context: NSManagedObjectContext) {
        self.context = context
    }
    
    // Convenience initializer for production use (avoids triggering PersistenceController during tests)
    convenience init() {
        // Only access PersistenceController.shared when not in test mode
        guard !TestConfig.kIsRunningTests else {
            fatalError("BaseCoreDataService convenience initializer should not be used during tests. Use init(context:) instead.")
        }
        self.init(context: PersistenceController.shared.container.viewContext)
    }
    
    // MARK: - Fetch Operations
    // Fetch methods moved to BaseCoreDataService+Fetch.swift
    
    /// Save context with error handling and proper concurrency support
    /// - Parameter context: Optional context to save. If nil, uses the service's main context
    /// - Throws:
    ///   - `CoreDataError.saveFailed` if the save operation fails
    ///   - `CoreDataError.validationFailed` if Core Data validation fails
    ///   - `CoreDataError.contextNotFound` if the context is invalid
    func saveContext(_ context: NSManagedObjectContext? = nil) throws {
        let saveContext = context ?? self.context
        guard saveContext.hasChanges else {
            clearError()
            return
        }
        do {
            try saveContext.save()
            clearError()
        } catch {
            setError("Failed to save context: \(error.localizedDescription)")
            throw createError(code: .contextSaveFailed, message: error.localizedDescription)
        }
    }
    
    /// Save context asynchronously (required by AsyncCoreDataServiceProtocol)
    func saveAsync() async throws {
        let ctx = context
        try await ctx.perform {
            if ctx.hasChanges {
                try ctx.save()
            }
        }
    }
    
    /// Rollback context asynchronously (required by AsyncCoreDataServiceProtocol)
    func rollbackAsync() async {
        let ctx = context
        await ctx.perform {
            ctx.rollback()
        }
    }
    
    /// Refresh object asynchronously (required by AsyncCoreDataServiceProtocol)
    func refreshAsync<T: NSManagedObject>(_ object: T) async {
        let ctx = context
        await ctx.perform {
            ctx.refresh(object, mergeChanges: true)
        }
    }
    
    // MARK: - Common CRUD Operations
    
    /// Create a new entity with error handling (does not save automatically)
    func createEntity<T: NSManagedObject>(
        entityName: String,
        context: NSManagedObjectContext? = nil,
        configure: (T) -> Void
    ) throws -> T {
        let createContext = context ?? self.context
        
        // Validate input parameters
        guard !entityName.isEmpty else {
            throw createError(
                code: .entityCreationFailed,
                message: "Entity name cannot be empty"
            )
        }
        
        guard let entity = NSEntityDescription.entity(forEntityName: entityName, in: createContext) else {
            throw createError(
                code: .entityCreationFailed,
                message: "Failed to create \(entityName) entity"
            )
        }
        
        let object = T(entity: entity, insertInto: createContext)
        configure(object)
        return object
    }
    
    /// Delete entity with error handling (does not save automatically)
    func deleteEntity(_ entity: NSManagedObject, context: NSManagedObjectContext? = nil) throws {
        let deleteContext = context ?? self.context
        
        // Validate entity is in context
        guard deleteContext.object(with: entity.objectID) === entity else {
            throw createError(
                code: .entityNotFoundInContext,
                message: "Entity not found in context"
            )
        }
        
        deleteContext.delete(entity)
    }
    
    /// Update entity with error handling and safe casting (does not save automatically)
    func updateEntity<T: NSManagedObject>(
        _ entity: T,
        context: NSManagedObjectContext? = nil,
        configure: (T) -> Void
    ) throws {
        let updateContext = context ?? self.context
        
        guard let entityInContext = updateContext.object(with: entity.objectID) as? T else {
            throw createError(
                code: .entityNotFoundInContext,
                message: "Entity not found in context or wrong type"
            )
        }
        
        configure(entityInContext)
    }
    
    // MARK: - Batch Operations
    
    /// Create multiple entities in a batch
    func createEntities<T: NSManagedObject>(
        entityName: String,
        count: Int,
        context: NSManagedObjectContext? = nil,
        configure: (T, Int) -> Void
    ) throws -> [T] {
        let createContext = context ?? self.context
        
        // Validate input parameters
        guard !entityName.isEmpty else {
            throw createError(
                code: .entityCreationFailed,
                message: "Entity name cannot be empty"
            )
        }
        
        guard count > 0 else {
            throw createError(
                code: .entityCreationFailed,
                message: "Count must be greater than 0"
            )
        }
        
        var entities: [T] = []
        
        for i in 0..<count {
            let entity = try createEntity(entityName: entityName, context: createContext) { (object: T) in
                configure(object, i)
            }
            entities.append(entity)
        }
        
        return entities
    }
    
    /// Delete multiple entities in a batch
    func deleteEntities(_ entities: [NSManagedObject], context: NSManagedObjectContext? = nil) throws {
        let deleteContext = context ?? self.context
        
        for entity in entities {
            try deleteEntity(entity, context: deleteContext)
        }
    }
    
    // MARK: - Background Operations
    // Background context and transaction methods moved to BaseCoreDataService+Background.swift
    
    // MARK: - Error Handling
    
    /// Set error message and clear loading state
    func setError(_ message: String) {
        errorMessage = message
        isLoading = false
    }
    
    /// Clear error message
    func clearError() {
        errorMessage = nil
    }
    
    /// Set loading state
    func setLoading(_ loading: Bool) {
        isLoading = loading
        if loading {
            clearError()
        }
    }
    
    /// Create standardized error with domain and code
    func createError(code: ErrorCode, message: String) -> NSError {
        NSError(
            domain: Constants.defaultErrorDomain,
            code: code.rawValue,
            userInfo: [NSLocalizedDescriptionKey: message]
        )
    }
}
