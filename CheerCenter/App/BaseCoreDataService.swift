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
    
    // MARK: - Common Fetch Patterns
    
    /// Generic fetch method with error handling and proper concurrency support
    /// - Parameters:
    ///   - entityName: The Core Data entity name to fetch
    ///   - predicate: Optional predicate for filtering results
    ///   - sortDescriptors: Optional sort descriptors for ordering results
    ///   - context: Optional context to use for the fetch operation
    /// - Returns: Array of fetched objects of type T
    /// - Throws: 
    ///   - `CoreDataError.entityNotFound` if entity name is empty or entity doesn't exist
    ///   - `CoreDataError.fetchFailed` if the fetch operation fails
    ///   - `CoreDataError.contextNotFound` if the context is invalid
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
        return try await fetchContext.perform {
            try fetchContext.fetch(request)
        }
    }
    
    /// Fetch with background context for performance
    func fetchInBackground<T: NSManagedObject>(
        entityName: String,
        predicate: NSPredicate? = nil,
        sortDescriptors: [NSSortDescriptor] = []
    ) async throws -> [T] {
        // Validate entity name first
        guard let coordinator = await getCoordinator(),
              coordinator.managedObjectModel.entitiesByName[entityName] != nil else {
            throw createError(code: .entityNotFound, message: "Entity '\(entityName)' not found in model")
        }
        
        let backgroundContext = try await createBackgroundContext()
        
        let requestData = FetchRequestData(
            entityName: entityName,
            predicate: predicate,
            sortDescriptors: sortDescriptors
        )
        
        return try await withCheckedThrowingContinuation { continuation in
            backgroundContext.perform {
                do {
                    let request = NSFetchRequest<T>(entityName: requestData.entityName)
                    request.predicate = requestData.predicate
                    request.sortDescriptors = requestData.sortDescriptors
                    request.fetchBatchSize = Constants.fetchBatchSize
                    
                    let objects = try backgroundContext.fetch(request)
                    backgroundContext.reset()
                    continuation.resume(returning: objects)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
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
    
    // MARK: - Background Context Creation
    
    /// Safely retrieves the persistent store coordinator from the main actor context
    /// - Returns: The persistent store coordinator, or nil if not available
    private func getCoordinator() async -> NSPersistentStoreCoordinator? {
        await MainActor.run { context.persistentStoreCoordinator }
    }
    
    /// Create a background context from the same coordinator as this service's context
    /// This ensures test isolation - tests get contexts from test store, production gets from production store
    private func createBackgroundContext() async throws -> NSManagedObjectContext {
        guard let coordinator = await getCoordinator() else {
            throw createError(code: .contextSaveFailed, message: "No persistent store coordinator")
        }
        
        let backgroundContext = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
        backgroundContext.persistentStoreCoordinator = coordinator
        backgroundContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        return backgroundContext
    }
    
    // MARK: - Transaction Support
    
    /// Perform operation in a transaction with automatic save
    func performTransaction<T>(
        operation: @escaping (NSManagedObjectContext) throws -> T
    ) async throws -> T {
        let backgroundContext = try await createBackgroundContext()
        return try await backgroundContext.perform {
            let result = try operation(backgroundContext)
            if backgroundContext.hasChanges {
                try backgroundContext.save()
            }
            return result
        }
    }
    
    /// Perform operation in a transaction without automatic save
    func performTransactionWithoutSave<T>(
        operation: @escaping (NSManagedObjectContext) throws -> T
    ) async throws -> T {
        let backgroundContext = try await createBackgroundContext()
        return try await backgroundContext.perform {
            try operation(backgroundContext)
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
        NSError(
            domain: Constants.defaultErrorDomain,
            code: code.rawValue,
            userInfo: [NSLocalizedDescriptionKey: message]
        )
    }
    
    // MARK: - Background Context Operations
    
    /// Perform operation in background context
    func performInBackground<T>(
        operation: @escaping (NSManagedObjectContext) throws -> T
    ) async throws -> T {
        let backgroundContext = try await createBackgroundContext()
        return try await backgroundContext.perform {
            try operation(backgroundContext)
        }
    }
    
    /// Perform operation in background context and save
    func performInBackgroundAndSave<T>(
        operation: @escaping (NSManagedObjectContext) throws -> T
    ) async throws -> T {
        let backgroundContext = try await createBackgroundContext()
        return try await backgroundContext.perform {
            let result = try operation(backgroundContext)
            if backgroundContext.hasChanges {
                // #region agent log
                let logPath = "/Users/ianrichardson/Projects/CheerCenter/.cursor/debug.log"
                let insertedCount = backgroundContext.insertedObjects.count
                let updatedCount = backgroundContext.updatedObjects.count
                let deletedCount = backgroundContext.deletedObjects.count
                let logEntry = "{\"location\":\"BaseCoreDataService.swift:performInBackgroundAndSave\",\"message\":\"Background context saving\",\"data\":{\"inserted\":\(insertedCount),\"updated\":\(updatedCount),\"deleted\":\(deletedCount)},\"timestamp\":\(Date().timeIntervalSince1970 * 1000),\"sessionId\":\"debug-session\",\"hypothesisId\":\"H1\"}\n"
                if let data = logEntry.data(using: .utf8), let handle = FileHandle(forWritingAtPath: logPath) { handle.seekToEndOfFile(); handle.write(data); handle.closeFile() } else { FileManager.default.createFile(atPath: logPath, contents: logEntry.data(using: .utf8), attributes: nil) }
                // #endregion
                try backgroundContext.save()
            }
            return result
        }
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
    
    /// Fetch entities for a specific team in background
    nonisolated func fetchForTeamInBackground<T: NSManagedObject>(
        entityName: String,
        team: NSManagedObject,
        sortDescriptors: [NSSortDescriptor] = []
    ) async throws -> [T] {
        guard let coordinator = await getCoordinator() else {
            throw createError(code: .contextSaveFailed, message: "No persistent store coordinator")
        }
        
        let backgroundContext = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
        backgroundContext.persistentStoreCoordinator = coordinator
        backgroundContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        
        // Capture objectID to avoid Sendable issues
        let teamObjectID = team.objectID
        nonisolated(unsafe) let unsafeSortDescriptors = sortDescriptors
        
        return try await withCheckedThrowingContinuation { continuation in
            backgroundContext.perform {
                do {
                    let teamInContext = backgroundContext.object(with: teamObjectID)
                    let predicate = NSPredicate(format: "team == %@", teamInContext)
                    let request = NSFetchRequest<T>(entityName: entityName)
                    request.predicate = predicate
                    request.sortDescriptors = unsafeSortDescriptors
                    request.fetchBatchSize = Constants.fetchBatchSize
                    request.returnsObjectsAsFaults = false
                    // Include team relationship to ensure it's loaded in background context
                    request.relationshipKeyPathsForPrefetching = ["team"]
                    let results = try backgroundContext.fetch(request)
                    continuation.resume(returning: results)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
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

    /// Count entities for a specific team
    nonisolated func countForTeam(
        entityName: String,
        team: NSManagedObject
    ) async throws -> Int {
        guard let coordinator = await getCoordinator() else {
            throw createError(code: .contextSaveFailed, message: "No persistent store coordinator")
        }
        
        let backgroundContext = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
        backgroundContext.persistentStoreCoordinator = coordinator
        backgroundContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        
        // Capture objectID to avoid Sendable issues
        let teamObjectID = team.objectID
        
        return try await withCheckedThrowingContinuation { continuation in
            backgroundContext.perform {
                do {
                    let teamInContext = backgroundContext.object(with: teamObjectID)
                    let request = NSFetchRequest<NSFetchRequestResult>(entityName: entityName)
                    
                    // Create appropriate predicate based on entity type
                    let predicate: NSPredicate
                    switch entityName {
                    case "Skill":
                        // Skills are related to teams through routines
                        predicate = NSPredicate(format: "routine.team == %@", teamInContext)
                    case "Section":
                        // Sections are related to teams through routines
                        predicate = NSPredicate(format: "routine.team == %@", teamInContext)
                    case "SkillPerformance":
                        // SkillPerformances are related to teams through sessions
                        predicate = NSPredicate(format: "session.team == %@", teamInContext)
                    case "Routine":
                        // Routines have direct team relationship
                        predicate = NSPredicate(format: "team == %@", teamInContext)
                    default:
                        // Most entities have direct team relationship
                        predicate = NSPredicate(format: "team == %@", teamInContext)
                    }
                    
                    request.predicate = predicate
                    request.includesPropertyValues = false
                    let count = try backgroundContext.count(for: request)
                    continuation.resume(returning: count)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    /// Count entities for a specific routine
    nonisolated func countForRoutine(
        entityName: String,
        routine: NSManagedObject
    ) async throws -> Int {
        guard let coordinator = await getCoordinator() else {
            throw createError(code: .contextSaveFailed, message: "No persistent store coordinator")
        }
        
        let backgroundContext = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
        backgroundContext.persistentStoreCoordinator = coordinator
        backgroundContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        
        // Capture objectID to avoid Sendable issues
        let routineObjectID = routine.objectID
        
        return try await withCheckedThrowingContinuation { continuation in
            backgroundContext.perform {
                do {
                    let routineInContext = backgroundContext.object(with: routineObjectID)
                    let request = NSFetchRequest<NSFetchRequestResult>(entityName: entityName)
                    request.predicate = NSPredicate(format: "routine == %@", routineInContext)
                    request.includesPropertyValues = false
                    let count = try backgroundContext.count(for: request)
                    continuation.resume(returning: count)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    /// Count entities with an optional predicate on a background thread
    /// - Warning: The provided predicate must be sendable or created in a way that is safe for concurrency.
    ///            Predicates containing NSManagedObjects from a different context will cause crashes.
    func count(entityName: String, predicate: NSPredicate? = nil) async throws -> Int {
        let backgroundContext = try await createBackgroundContext()
        
        let requestData = CountRequestData(entityName: entityName, predicate: predicate)
        
        return try await backgroundContext.perform {
            let request = NSFetchRequest<NSFetchRequestResult>(entityName: requestData.entityName)
            request.predicate = requestData.predicate
            return try backgroundContext.count(for: request)
        }
    }
}
