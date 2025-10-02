@preconcurrency import CoreData
import Foundation
import SwiftUI

/// Base service that provides common Core Data operations and patterns
class BaseCoreDataService: ObservableObject, AsyncCoreDataServiceProtocol {
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    let context: NSManagedObjectContext
    let backgroundContextPool: BackgroundContextPool
    
    init(context: NSManagedObjectContext = PersistenceController.shared.container.viewContext, backgroundContextPool: BackgroundContextPool? = nil) {
        self.context = context
        self.backgroundContextPool = backgroundContextPool ?? BackgroundContextPool.shared
    }
    
    // MARK: - Common Fetch Patterns
    
    /// Generic fetch method with error handling
    func fetch<T: NSManagedObject>(
        entityName: String,
        predicate: NSPredicate? = nil,
        sortDescriptors: [NSSortDescriptor] = [],
        context: NSManagedObjectContext? = nil
    ) async throws -> [T] {
        let fetchContext = context ?? self.context
        
        // Validate entity name
        guard NSEntityDescription.entity(forEntityName: entityName, in: fetchContext) != nil else {
            throw NSError(domain: "CoreDataService", code: 1, userInfo: [NSLocalizedDescriptionKey: "Entity '\(entityName)' not found"])
        }
        
        let request = NSFetchRequest<T>(entityName: entityName)
        request.predicate = predicate
        request.sortDescriptors = sortDescriptors
        // Reduce peak memory during larger fetches
        request.fetchBatchSize = 50
        request.returnsObjectsAsFaults = true
        
        // Ensure we're on the correct queue for the context
        if fetchContext.concurrencyType == .privateQueueConcurrencyType {
            return try await withCheckedThrowingContinuation { continuation in
                fetchContext.perform { [request] in
                    do {
                        let result = try fetchContext.fetch(request)
                        continuation.resume(returning: result)
                    } catch {
                        continuation.resume(throwing: error)
                    }
                }
            }
        } else {
            return try fetchContext.fetch(request)
        }
    }
    
    /// Fetch with background context for performance using context pool
    func fetchInBackground<T: NSManagedObject>(
        entityName: String,
        predicate: NSPredicate? = nil,
        sortDescriptors: [NSSortDescriptor] = []
    ) async throws -> [T] {
        return try await backgroundContextPool.fetchInBackground(
            entityName: entityName,
            predicate: predicate,
            sortDescriptors: sortDescriptors
        )
    }
    
    /// Save context with error handling
    func saveContext(_ context: NSManagedObjectContext? = nil) throws {
        let saveContext = context ?? self.context
        
        // Check if there are changes to save
        guard saveContext.hasChanges else {
            return
        }
        
        // Ensure we're on the correct queue for the context
        if saveContext.concurrencyType == .privateQueueConcurrencyType {
            throw NSError(domain: "CoreDataService", code: 2, userInfo: [NSLocalizedDescriptionKey: "Cannot save private queue context from main thread. Use saveInBackground instead."])
        }
        
        try saveContext.save()
    }
    
    /// Save context asynchronously
    func saveAsync() async throws {
        try await context.saveAsync()
    }
    
    /// Rollback context asynchronously
    func rollbackAsync() async {
        _ = await context.performAsyncResult {
            self.context.rollback()
        }
    }
    
    /// Refresh object asynchronously
    func refreshAsync<T: NSManagedObject>(_ object: T) async {
        _ = await context.performAsyncResult {
            self.context.refresh(object, mergeChanges: true)
        }
    }
    
    /// Save context in background
    func saveInBackground(_ context: NSManagedObjectContext) async throws {
        try await withCheckedThrowingContinuation { continuation in
            context.perform {
                do {
                    try context.save()
                    continuation.resume()
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    // MARK: - Common CRUD Operations
    
    /// Create a new entity with error handling
    func createEntity<T: NSManagedObject>(
        entityName: String,
        context: NSManagedObjectContext? = nil,
        configure: (T) -> Void
    ) throws -> T {
        let createContext = context ?? self.context
        guard let entity = NSEntityDescription.entity(forEntityName: entityName, in: createContext) else {
            throw NSError(domain: "EntityCreation", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to create \(entityName) entity"])
        }
        
        let object = T(entity: entity, insertInto: createContext)
        configure(object)
        return object
    }
    
    /// Delete entity with error handling
    func deleteEntity(_ entity: NSManagedObject, context: NSManagedObjectContext? = nil) throws {
        let deleteContext = context ?? self.context
        deleteContext.delete(entity)
        try saveContext(deleteContext)
    }
    
    /// Update entity with error handling
    func updateEntity<T: NSManagedObject>(
        _ entity: T,
        context: NSManagedObjectContext? = nil,
        configure: (T) -> Void
    ) throws {
        let updateContext = context ?? self.context
        let entityInContext = updateContext.object(with: entity.objectID) as! T
        configure(entityInContext)
        try saveContext(updateContext)
    }
    
    // MARK: - Team-specific Fetch Patterns
    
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
        teamID: NSManagedObjectID
    ) async throws -> Int {
        return try await backgroundContextPool.countForTeamInBackground(
            entityName: entityName,
            teamID: teamID
        )
    }

    /// Count entities for a specific routine using context pool
    func countForRoutine(
        entityName: String,
        routineID: NSManagedObjectID
    ) async throws -> Int {
        return try await backgroundContextPool.countForRoutineInBackground(
            entityName: entityName,
            routineID: routineID
        )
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
    
    // MARK: - Background Context Operations
    
    /// Perform operation in background context using context pool
    func performInBackground<T>(
        operation: @escaping (NSManagedObjectContext) throws -> T
    ) async throws -> T {
        return try await backgroundContextPool.perform(operation: operation)
    }
    
    /// Perform operation in background context and save using context pool
    func performInBackgroundAndSave<T>(
        operation: @escaping (NSManagedObjectContext) throws -> T
    ) async throws -> T {
        return try await backgroundContextPool.performWithBackgroundContextAndSave(operation: operation)
    }
    
    /// Force refresh of the main context to ensure latest data is available
    func refreshMainContext() {
        context.refreshAllObjects()
    }
}
