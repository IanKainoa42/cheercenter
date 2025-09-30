import CoreData
import Foundation
import SwiftUI

/// A pool of reusable background NSManagedObjectContext instances to avoid creating new contexts for each operation
class BackgroundContextPool: ObservableObject {
    static let shared = BackgroundContextPool()
    
    private let coordinator: NSPersistentStoreCoordinator
    private var availableContexts: [NSManagedObjectContext] = []
    private var inUseContexts: Set<ObjectIdentifier> = []
    private let maxPoolSize = 5
    private let queue = DispatchQueue(label: "BackgroundContextPool", attributes: .concurrent)
    
    // Track modified objects for better synchronization
    private var modifiedObjectIDs: Set<NSManagedObjectID> = []
    private let modifiedObjectsQueue = DispatchQueue(label: "ModifiedObjectsQueue", attributes: .concurrent)
    
    private init() {
        // Get the coordinator from the main context
        self.coordinator = PersistenceController.shared.container.viewContext.persistentStoreCoordinator!
    }
    
    /// Initialize with a specific coordinator (for testing or custom setups)
    init(coordinator: NSPersistentStoreCoordinator) {
        self.coordinator = coordinator
    }
    
    /// Get a background context from the pool
    func getBackgroundContext() -> NSManagedObjectContext {
        return queue.sync {
            // Try to reuse an available context
            if let context = availableContexts.popLast() {
                inUseContexts.insert(ObjectIdentifier(context))
                return context
            }
            
            // Create a new context if pool is not full
            if availableContexts.count + inUseContexts.count < maxPoolSize {
                let context = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
                context.persistentStoreCoordinator = coordinator
                context.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
                // Don't enable automatic merging since we don't have a parent context
                // We'll handle merging manually through notifications
                inUseContexts.insert(ObjectIdentifier(context))
                return context
            }
            
            // If pool is full, create a temporary context (fallback)
            let context = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
            context.persistentStoreCoordinator = coordinator
            context.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
            // Don't enable automatic merging since we don't have a parent context
            return context
        }
    }
    
    /// Return a context to the pool for reuse
    func returnContext(_ context: NSManagedObjectContext) {
        queue.async(flags: .barrier) { [weak self] in
            guard let self = self else { return }
            // Only return contexts that were created by this pool
            if self.inUseContexts.contains(ObjectIdentifier(context)) {
                // Reset the context to clean state on its own queue
                context.performAndWait {
                    context.reset()
                }
                self.inUseContexts.remove(ObjectIdentifier(context))
                self.availableContexts.append(context)
            }
        }
    }
    
    /// Perform an operation with a background context from the pool
    func performWithBackgroundContext<T>(
        operation: @escaping (NSManagedObjectContext) throws -> T
    ) async throws -> T {
        let context = getBackgroundContext()
        let isPooledContext = inUseContexts.contains(ObjectIdentifier(context))
        
        defer {
            // Only return pooled contexts to the pool
            if isPooledContext {
                self.returnContext(context)
            }
        }
        
        return try await withCheckedThrowingContinuation { continuation in
            context.perform {
                do {
                    let result = try operation(context)
                    continuation.resume(returning: result)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    /// Simple perform method that matches the requested API
    func perform<T>(operation: @escaping (NSManagedObjectContext) throws -> T) async throws -> T {
        return try await performWithBackgroundContext(operation: operation)
    }
    
    /// Perform an operation with a background context and save
    func performWithBackgroundContextAndSave<T>(
        operation: @escaping (NSManagedObjectContext) throws -> T
    ) async throws -> T {
        let context = getBackgroundContext()
        let isPooledContext = inUseContexts.contains(ObjectIdentifier(context))
        
        defer {
            // Only return pooled contexts to the pool
            if isPooledContext {
                self.returnContext(context)
            }
        }
        
        return try await withCheckedThrowingContinuation { continuation in
            context.perform {
                do {
                    let result = try operation(context)
                    
                    // Check if there are changes to save
                    if context.hasChanges {
                        // Track modified objects before saving
                        let insertedObjects = context.insertedObjects
                        let updatedObjects = context.updatedObjects
                        let deletedObjects = context.deletedObjects
                        
                        let modifiedIDs = Set(insertedObjects.compactMap { $0.objectID } +
                                            updatedObjects.compactMap { $0.objectID } +
                                            deletedObjects.compactMap { $0.objectID })
                        
                        try context.save()
                        
                        // Track modified objects for better synchronization
                        self.trackModifiedObjects(modifiedIDs)
                        
                        // Post notification on main thread to refresh main context
                        DispatchQueue.main.async {
                            NotificationCenter.default.post(
                                name: .NSManagedObjectContextDidSave,
                                object: context
                            )
                        }
                    }
                    
                    continuation.resume(returning: result)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    /// Clear all contexts from the pool (useful for testing or memory management)
    func clearPool() {
        queue.async(flags: .barrier) {
            self.availableContexts.removeAll()
            self.inUseContexts.removeAll()
        }
    }
    
    /// Get pool statistics for debugging
    func getPoolStats() -> (available: Int, inUse: Int, total: Int) {
        return queue.sync {
            (available: availableContexts.count, 
             inUse: inUseContexts.count, 
             total: availableContexts.count + inUseContexts.count)
        }
    }
    
    /// Get current context count for testing
    var currentContextCount: Int {
        return queue.sync {
            availableContexts.count + inUseContexts.count
        }
    }
    
    /// Get a context (alias for getBackgroundContext for testing compatibility)
    func getContext() -> NSManagedObjectContext {
        return getBackgroundContext()
    }
    
    // MARK: - Modified Objects Tracking
    
    /// Track modified objects for better synchronization
    private func trackModifiedObjects(_ objectIDs: Set<NSManagedObjectID>) {
        modifiedObjectsQueue.async(flags: .barrier) {
            self.modifiedObjectIDs.formUnion(objectIDs)
        }
    }
    
    /// Get and clear tracked modified objects
    private func getAndClearModifiedObjects() -> Set<NSManagedObjectID> {
        return modifiedObjectsQueue.sync(flags: .barrier) {
            let modified = self.modifiedObjectIDs
            self.modifiedObjectIDs.removeAll()
            return modified
        }
    }
    
    /// Refresh specific objects in the main context
    func refreshModifiedObjectsInMainContext() {
        let modifiedObjects = getAndClearModifiedObjects()
        guard !modifiedObjects.isEmpty else { return }
        
        DispatchQueue.main.async {
            let mainContext = PersistenceController.shared.container.viewContext
            for objectID in modifiedObjects {
                // Only refresh if the object exists in the main context
                if let object = try? mainContext.existingObject(with: objectID) {
                    mainContext.refresh(object, mergeChanges: true)
                }
            }
        }
    }
}

// MARK: - Convenience Extensions

extension BackgroundContextPool {
    /// Perform a fetch operation with a pooled background context
    func fetchInBackground<T: NSManagedObject>(
        entityName: String,
        predicate: NSPredicate? = nil,
        sortDescriptors: [NSSortDescriptor] = []
    ) async throws -> [T] {
        return try await performWithBackgroundContext { context in
            let request = NSFetchRequest<T>(entityName: entityName)
            request.predicate = predicate
            request.sortDescriptors = sortDescriptors
            return try context.fetch(request)
        }
    }
    
    /// Perform a count operation with a pooled background context
    func countInBackground(
        entityName: String,
        predicate: NSPredicate? = nil
    ) async throws -> Int {
        return try await performWithBackgroundContext { context in
            let request = NSFetchRequest<NSFetchRequestResult>(entityName: entityName)
            request.predicate = predicate
            return try context.count(for: request)
        }
    }
    
    /// Perform a team-specific fetch with a pooled background context
    func fetchForTeamInBackground<T: NSManagedObject>(
        entityName: String,
        team: NSManagedObject,
        sortDescriptors: [NSSortDescriptor] = []
    ) async throws -> [T] {
        return try await performWithBackgroundContext { context in
            // Use objectID comparison to avoid context isolation issues
            let predicate = NSPredicate(format: "team.objectID == %@", team.objectID)
            let request = NSFetchRequest<T>(entityName: entityName)
            request.predicate = predicate
            request.sortDescriptors = sortDescriptors
            return try context.fetch(request)
        }
    }
    
    /// Perform a routine-specific fetch with a pooled background context
    func fetchForRoutineInBackground<T: NSManagedObject>(
        entityName: String,
        routine: NSManagedObject,
        sortDescriptors: [NSSortDescriptor] = []
    ) async throws -> [T] {
        return try await performWithBackgroundContext { context in
            // Use objectID comparison to avoid context isolation issues
            let predicate = NSPredicate(format: "routine.objectID == %@", routine.objectID)
            let request = NSFetchRequest<T>(entityName: entityName)
            request.predicate = predicate
            request.sortDescriptors = sortDescriptors
            return try context.fetch(request)
        }
    }
    
    /// Count entities for a specific team using a pooled background context
    func countForTeamInBackground(
        entityName: String,
        teamID: NSManagedObjectID
    ) async throws -> Int {
        return try await performWithBackgroundContext { context in
            let request = NSFetchRequest<NSFetchRequestResult>(entityName: entityName)
            // Use objectID comparison to avoid context isolation issues
            request.predicate = NSPredicate(format: "team.objectID == %@", teamID)
            return try context.count(for: request)
        }
    }
    
    /// Count entities for a specific routine using a pooled background context
    func countForRoutineInBackground(
        entityName: String,
        routineID: NSManagedObjectID
    ) async throws -> Int {
        return try await performWithBackgroundContext { context in
            let request = NSFetchRequest<NSFetchRequestResult>(entityName: entityName)
            // Use objectID comparison to avoid context isolation issues
            request.predicate = NSPredicate(format: "routine.objectID == %@", routineID)
            return try context.count(for: request)
        }
    }
}
