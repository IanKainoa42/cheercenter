//
//  BackgroundContextPool.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation
#if canImport(UIKit)
import UIKit
#endif

/// A pool of reusable background NSManagedObjectContext instances to avoid creating new contexts for each operation
class BackgroundContextPool: ObservableObject {
    
    // MARK: - Constants
    
    private enum Constants {
        static let maxPoolSize = 5
        static let queueLabel = "BackgroundContextPool"
    }
    
    static var _shared: BackgroundContextPool?
    static var shared: BackgroundContextPool {
        if let shared = _shared {
            return shared
        }
        fatalError("BackgroundContextPool.shared must be initialized with a coordinator first. Use BackgroundContextPool.initialize(with:)")
    }
    
    private var memoryWarningObserver: NSObjectProtocol?
    private let coordinator: NSPersistentStoreCoordinator
    private var availableContexts: [NSManagedObjectContext] = []
    private var inUseContexts: Set<NSManagedObjectContext> = []
    private let maxPoolSize = Constants.maxPoolSize
    private let queue = DispatchQueue(label: Constants.queueLabel, attributes: .concurrent)
    
    /// Initialize the shared instance with a coordinator
    /// If already initialized with the same coordinator, returns the existing instance
    /// If initialized with a different coordinator, creates a new instance (for test isolation)
    static func initialize(with coordinator: NSPersistentStoreCoordinator) {
        // If already initialized with the same coordinator, keep existing instance
        if let existingPool = _shared, existingPool.coordinator === coordinator {
            return
        }
        // Create new instance for new coordinator (important for test isolation)
        _shared = BackgroundContextPool(coordinator: coordinator)
    }
    
    private init(coordinator: NSPersistentStoreCoordinator) {
        self.coordinator = coordinator
        
        // Proactively release pooled contexts on memory warnings
        #if canImport(UIKit)
        memoryWarningObserver = NotificationCenter.default.addObserver(
            forName: UIApplication.didReceiveMemoryWarningNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.clearPool()
        }
        #endif
    }

    deinit {
        #if canImport(UIKit)
        if let token = memoryWarningObserver {
            NotificationCenter.default.removeObserver(token)
        }
        #endif
    }
    
    
    /// Get a background context from the pool
    func getBackgroundContext() -> NSManagedObjectContext {
        return queue.sync(flags: .barrier) {
            // Try to reuse an available context
            if let context = availableContexts.popLast() {
                // Validate context before adding to inUseContexts
                guard context.persistentStoreCoordinator != nil else {
                    // Context is invalid, create a new one
                    let newContext = createConfiguredContext()
                    inUseContexts.insert(newContext)
                    return newContext
                }
                inUseContexts.insert(context)
                return context
            }
            
            // Create a new context if pool is not full
            if availableContexts.count + inUseContexts.count < maxPoolSize {
                let context = createConfiguredContext()
                inUseContexts.insert(context)
                return context
            }
            
            // If pool is full, create a temporary context (fallback)
            // This context will not be returned to the pool
            return createConfiguredContext()
        }
    }
    
    /// Create a properly configured context
    private func createConfiguredContext() -> NSManagedObjectContext {
        let context = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
        context.persistentStoreCoordinator = coordinator
        context.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        // Enable automatic merging to ensure data consistency
        context.automaticallyMergesChangesFromParent = true
        // Set staleness interval to 0 to always fetch fresh data
        context.stalenessInterval = 0
        return context
    }
    
    /// Return a context to the pool for reuse
    func returnContext(_ context: NSManagedObjectContext) {
        queue.async(flags: .barrier) {
            // Validate context before attempting to return it
            guard context.persistentStoreCoordinator != nil else {
                return
            }
            
            // Only return contexts that were created by this pool
            if self.inUseContexts.contains(context) {
                // Reset the context to clean state on its own queue
                context.performAndWait {
                    // Safely reset the context
                    if context.hasChanges {
                        context.rollback()
                    }
                    context.reset()
                }
                self.inUseContexts.remove(context)
                self.availableContexts.append(context)
            }
        }
    }
    
    /// Perform an operation with a background context from the pool
    func performWithBackgroundContext<T>(
operation: @escaping (NSManagedObjectContext) throws -> T
    ) async throws -> T {
        let context = getBackgroundContext()
        
        // Validate context before proceeding
        guard context.persistentStoreCoordinator != nil else {
            throw NSError(domain: "BackgroundContextPool", code: 1, userInfo: [NSLocalizedDescriptionKey: "Context has no persistent store coordinator"])
        }
        
        // Check if this is a pooled context safely
        let isPooledContext = queue.sync {
            inUseContexts.contains(context)
        }
        
        defer {
            // Only return pooled contexts to the pool
            if isPooledContext {
                self.returnContext(context)
            }
        }
        
        return try await withCheckedThrowingContinuation { continuation in
            context.perform {
                do {
                    // Double-check context validity inside the perform block
                    guard context.persistentStoreCoordinator != nil else {
                        throw NSError(domain: "BackgroundContextPool", code: 1, userInfo: [NSLocalizedDescriptionKey: "Context has no persistent store coordinator"])
                    }
                    
                    // Force the context to see the latest data from the persistent store
                    // This is critical for test environments where data is saved in main context
                    context.stalenessInterval = 0
                    context.refreshAllObjects()
                    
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
        
        // Validate context before proceeding
        guard context.persistentStoreCoordinator != nil else {
            throw NSError(domain: "BackgroundContextPool", code: 1, userInfo: [NSLocalizedDescriptionKey: "Context has no persistent store coordinator"])
        }
        
        // Check if this is a pooled context safely
        let isPooledContext = queue.sync {
            inUseContexts.contains(context)
        }
        
        defer {
            // Only return pooled contexts to the pool
            if isPooledContext {
                self.returnContext(context)
            }
        }
        
        return try await withCheckedThrowingContinuation { continuation in
            context.perform {
                do {
                    // Double-check context validity inside the perform block
                    guard context.persistentStoreCoordinator != nil else {
                        throw NSError(domain: "BackgroundContextPool", code: 1, userInfo: [NSLocalizedDescriptionKey: "Context has no persistent store coordinator"])
                    }
                    
                    // Force the context to see the latest data from the persistent store
                    // This is critical for test environments where data is saved in main context
                    context.stalenessInterval = 0
                    context.refreshAllObjects()
                    
                    let result = try operation(context)
                    
                    // Check if there are changes to save
                    if context.hasChanges {
                        try context.save()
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
        queue.sync(flags: .barrier) {
            // Reset contexts to drop cached objects and release memory
            for context in self.availableContexts {
                context.performAndWait {
                    if context.hasChanges { context.rollback() }
                    context.reset()
                }
            }
            self.availableContexts.removeAll()
            self.inUseContexts.removeAll()
        }
    }
    
    /// Refresh all pooled contexts to ensure they see the latest data
    func refreshAllContexts() {
        queue.sync(flags: .barrier) {
            for context in self.availableContexts {
                context.performAndWait {
                    context.refreshAllObjects()
                }
            }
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
            request.fetchBatchSize = 50
            request.returnsObjectsAsFaults = false  // Load relationships properly
            
            // Prefetch relationships to ensure they're loaded properly
            // This helps avoid cross-context relationship issues
            if entityName == "Athlete" {
                request.relationshipKeyPathsForPrefetching = ["team"]
            } else if entityName == "Skill" {
                request.relationshipKeyPathsForPrefetching = ["routine"]
            }
            
            // Ensure relationships are loaded by setting additional properties
            request.includesPendingChanges = false  // Don't include unsaved changes
            request.shouldRefreshRefetchedObjects = true  // Refresh objects to ensure fresh data
            
            request.includesPropertyValues = true  // Ensure properties are loaded
            request.includesSubentities = true    // Include subentities
            
            // Force immediate loading of all properties and relationships
            request.resultType = .managedObjectResultType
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
            request.includesPropertyValues = false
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
            // Get the team object in the background context
            let teamInContext = context.object(with: team.objectID)
            let predicate = NSPredicate(format: "team == %@", teamInContext)
            let request = NSFetchRequest<T>(entityName: entityName)
            request.predicate = predicate
            request.sortDescriptors = sortDescriptors
            request.fetchBatchSize = 50
            request.returnsObjectsAsFaults = false  // Load relationships properly
            request.relationshipKeyPathsForPrefetching = ["team", "routine"]  // Prefetch relationships
            request.includesPropertyValues = true  // Ensure properties are loaded
            request.includesSubentities = true    // Include subentities
            
            // Force immediate loading of all properties and relationships
            request.resultType = .managedObjectResultType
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
            // Get the routine object in the background context
            let routineInContext = context.object(with: routine.objectID)
            let predicate = NSPredicate(format: "routine == %@", routineInContext)
            let request = NSFetchRequest<T>(entityName: entityName)
            request.predicate = predicate
            request.sortDescriptors = sortDescriptors
            request.fetchBatchSize = 50
            request.returnsObjectsAsFaults = false  // Load relationships properly
            request.relationshipKeyPathsForPrefetching = ["team", "routine"]  // Prefetch relationships
            request.includesPropertyValues = true  // Ensure properties are loaded
            request.includesSubentities = true    // Include subentities
            
            // Force immediate loading of all properties and relationships
            request.resultType = .managedObjectResultType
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
            // Get the team object in the background context
            let teamInContext = context.object(with: teamID)
            request.predicate = NSPredicate(format: "team == %@", teamInContext)
            request.includesPropertyValues = false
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
            // Get the routine object in the background context
            let routineInContext = context.object(with: routineID)
            request.predicate = NSPredicate(format: "routine == %@", routineInContext)
            request.includesPropertyValues = false
            return try context.count(for: request)
        }
    }
}
