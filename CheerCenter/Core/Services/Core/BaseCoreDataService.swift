//
//  BaseCoreDataService.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation

/// Base service that provides common Core Data operations and patterns
/// Handles CRUD operations, background processing, and error management
/// for all Core Data entities in the application.
class BaseCoreDataService: ObservableObject, AsyncCoreDataServiceProtocol {
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    let context: NSManagedObjectContext
    let backgroundContextPool: BackgroundContextPool
    
    // MARK: - Constants
    private enum Constants {
        static let fetchBatchSize = 50
        static let defaultErrorDomain = "BaseCoreDataService"
    }
    
    private enum ErrorCode: Int {
        case entityNotFound = 1_001
        case entityCreationFailed = 1_003
        case entityUpdateFailed = 1_004
        case entityNotFoundInContext = 1_005
        case contextSaveFailed = 1_006
    }
    
    init(context: NSManagedObjectContext = PersistenceController.shared.container.viewContext, backgroundContextPool: BackgroundContextPool? = nil) {
        self.context = context
        
        // Initialize BackgroundContextPool if not provided and not already initialized
        if let pool = backgroundContextPool {
            self.backgroundContextPool = pool
        } else {
            // Ensure the shared pool is initialized
            if BackgroundContextPool._shared == nil {
                BackgroundContextPool.initialize(with: context.persistentStoreCoordinator!)
            }
            // Use the private _shared property to avoid the fatal error check
            self.backgroundContextPool = BackgroundContextPool._shared!
        }
    }
    
    // MARK: - Common Fetch Patterns
    
    /// Generic fetch method with error handling and proper concurrency support
    func fetch<T: NSManagedObject>(
        entityName: String,
        predicate: NSPredicate? = nil,
        sortDescriptors: [NSSortDescriptor] = [],
        context: NSManagedObjectContext? = nil
    ) async throws -> [T] {
        let fetchContext = context ?? self.context
        
        // Validate input parameters
        guard !entityName.isEmpty else {
            throw createError(
                code: .entityNotFound,
                message: "Entity name cannot be empty"
            )
        }
        
        // Validate entity name
        guard NSEntityDescription.entity(forEntityName: entityName, in: fetchContext) != nil else {
            throw createError(
                code: .entityNotFound,
                message: "Entity '\(entityName)' not found"
            )
        }
        
        let request = NSFetchRequest<T>(entityName: entityName)
        request.predicate = predicate
        request.sortDescriptors = sortDescriptors
        request.fetchBatchSize = Constants.fetchBatchSize
        request.returnsObjectsAsFaults = true
        
        // Use performAsync for all contexts to ensure proper concurrency
        return try await fetchContext.performAsync {
            try fetchContext.fetch(request)
        }
    }
    
    /// Fetch with background context for performance using context pool
    func fetchInBackground<T: NSManagedObject>(
        entityName: String,
        predicate: NSPredicate? = nil,
        sortDescriptors: [NSSortDescriptor] = []
    ) async throws -> [T] {
        try await backgroundContextPool.fetchInBackground(
            entityName: entityName,
            predicate: predicate,
            sortDescriptors: sortDescriptors
        )
    }
    
    /// Save context with error handling and proper concurrency support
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
        try await performInBackgroundAndSave { context in
            try context.save()
        }
    }
    
    /// Rollback context asynchronously (required by AsyncCoreDataServiceProtocol)
    func rollbackAsync() async {
        do {
            try await performInBackground { context in
                context.rollback()
            }
        } catch {
            // Log error but don't throw to maintain protocol compliance
            print("Rollback failed: \(error.localizedDescription)")
        }
    }
    
    /// Refresh object asynchronously (required by AsyncCoreDataServiceProtocol)
    func refreshAsync<T: NSManagedObject>(_ object: T) async {
        do {
            try await performInBackground { context in
                context.refresh(object, mergeChanges: true)
            }
        } catch {
            // Log error but don't throw to maintain protocol compliance
            print("Refresh failed: \(error.localizedDescription)")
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
    
    // MARK: - Transaction Support
    
    /// Perform operation in a transaction with automatic rollback on error
    func performTransaction<T>(
        operation: @escaping (NSManagedObjectContext) throws -> T
    ) async throws -> T {
        return try await backgroundContextPool.performWithBackgroundContextAndSave { context in
            try operation(context)
        }
    }
    
    /// Perform operation in a transaction without automatic save
    func performTransactionWithoutSave<T>(
        operation: @escaping (NSManagedObjectContext) throws -> T
    ) async throws -> T {
        return try await backgroundContextPool.perform { context in
            try operation(context)
        }
    }
    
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
    private func createError(code: ErrorCode, message: String) -> NSError {
        return NSError(
            domain: Constants.defaultErrorDomain,
            code: code.rawValue,
            userInfo: [NSLocalizedDescriptionKey: message]
        )
    }
    
    // MARK: - Background Context Operations
    
    /// Perform operation in background context using context pool
    func performInBackground<T>(
        operation: @escaping (NSManagedObjectContext) throws -> T
    ) async throws -> T {
        try await backgroundContextPool.perform(operation: operation)
    }
    
    /// Perform operation in background context and save using context pool
    func performInBackgroundAndSave<T>(
        operation: @escaping (NSManagedObjectContext) throws -> T
    ) async throws -> T {
        try await backgroundContextPool.performWithBackgroundContextAndSave(operation: operation)
    }
}

// MARK: - Team-specific Operations
extension BaseCoreDataService {
    
    /// Fetch entities for a specific team
    func fetchForTeam<T: NSManagedObject>(
        entityName: String,
        team: NSManagedObject,
        sortDescriptors: [NSSortDescriptor] = [],
        context: NSManagedObjectContext? = nil
    ) async throws -> [T] {
        let predicate = NSPredicate(format: "team == %@", team)
        return try await fetch(
            entityName: entityName,
            predicate: predicate,
            sortDescriptors: sortDescriptors,
            context: context
        )
    }
    
    /// Fetch entities for a specific team in background using context pool
    func fetchForTeamInBackground<T: NSManagedObject>(
        entityName: String,
        team: NSManagedObject,
        sortDescriptors: [NSSortDescriptor] = []
    ) async throws -> [T] {
        return try await backgroundContextPool.fetchForTeamInBackground(
            entityName: entityName,
            team: team,
            sortDescriptors: sortDescriptors
        )
    }
    
    /// Fetch entities for a specific routine
    func fetchForRoutine<T: NSManagedObject>(
        entityName: String,
        routine: NSManagedObject,
        sortDescriptors: [NSSortDescriptor] = [],
        context: NSManagedObjectContext? = nil
    ) async throws -> [T] {
        let predicate = NSPredicate(format: "routine == %@", routine)
        return try await fetch(
            entityName: entityName,
            predicate: predicate,
            sortDescriptors: sortDescriptors,
            context: context
        )
    }

    /// Count entities for a specific team using context pool
    func countForTeam(
        entityName: String,
        team: NSManagedObject
    ) async throws -> Int {
        return try await backgroundContextPool.countForTeamInBackground(
            entityName: entityName,
            teamID: team.objectID
        )
    }

    /// Count entities for a specific routine using context pool
    func countForRoutine(
        entityName: String,
        routine: NSManagedObject
    ) async throws -> Int {
        return try await backgroundContextPool.countForRoutineInBackground(
            entityName: entityName,
            routineID: routine.objectID
        )
    }
}
