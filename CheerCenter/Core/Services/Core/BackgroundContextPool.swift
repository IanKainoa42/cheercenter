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
    private var inUseContexts: Set<ObjectIdentifier> = []
    private let maxPoolSize = 5
    private let queue = DispatchQueue(label: "BackgroundContextPool", attributes: .concurrent)
    
    /// Initialize the shared instance with a coordinator
    static func initialize(with coordinator: NSPersistentStoreCoordinator) {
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
                    inUseContexts.insert(ObjectIdentifier(newContext))
                    return newContext
                }
                inUseContexts.insert(ObjectIdentifier(context))
                return context
            }
            
            // Create a new context if pool is not full
            if availableContexts.count + inUseContexts.count < maxPoolSize {
                let context = createConfiguredContext()
                inUseContexts.insert(ObjectIdentifier(context))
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
        return context
    }
    
    /// Return a context to the pool for reuse
    func returnContext(_ context: NSManagedObjectContext) {
        queue.async(flags: .barrier) {
            // Validate context before attempting to return it
            guard context.persistentStoreCoordinator != nil else {
                print("⚠️ BackgroundContextPool: Attempted to return invalid context (no coordinator)")
                return
            }
            
            // Only return contexts that were created by this pool
            let contextID = ObjectIdentifier(context)
            if self.inUseContexts.contains(contextID) {
                // Reset the context to clean state on its own queue
                context.performAndWait {
                    // Safely reset the context
                    if context.hasChanges {
                        context.rollback()
                    }
                    context.reset()
                }
                self.inUseContexts.remove(contextID)
                self.availableContexts.append(context)
            } else {
                print("⚠️ BackgroundContextPool: Attempted to return context not managed by this pool")
            }
        }
    }
    
    /// Perform an operation with a background context from the pool
    func performWithBackgroundContext<T>(
        operation: @escaping (NSManagedObjectContext) throws -> T
    ) async throws -> T {
        print("🔄 BackgroundContextPool: Getting background context")
        let context = getBackgroundContext()
        
        // Validate context before proceeding
        guard context.persistentStoreCoordinator != nil else {
            print("❌ BackgroundContextPool: Context has no persistent store coordinator")
            throw NSError(domain: "BackgroundContextPool", code: 1, userInfo: [NSLocalizedDescriptionKey: "Context has no persistent store coordinator"])
        }
        
        let contextID = ObjectIdentifier(context)
        
        // Check if this is a pooled context safely
        let isPooledContext = queue.sync {
            inUseContexts.contains(contextID)
        }
        
        print("🔄 BackgroundContextPool: Context obtained, isPooled: \(isPooledContext)")
        
        defer {
            // Only return pooled contexts to the pool
            if isPooledContext {
                print("🔄 BackgroundContextPool: Returning context to pool")
                self.returnContext(context)
            }
        }
        
        print("🔄 BackgroundContextPool: Starting context.perform")
        return try await withCheckedThrowingContinuation { continuation in
            context.perform {
                print("🔄 BackgroundContextPool: Inside context.perform block")
                do {
                    // Double-check context validity inside the perform block
                    guard context.persistentStoreCoordinator != nil else {
                        print("❌ BackgroundContextPool: Context lost coordinator during operation")
                        throw NSError(domain: "BackgroundContextPool", code: 1, userInfo: [NSLocalizedDescriptionKey: "Context has no persistent store coordinator"])
                    }
                    
                    // Refresh all objects to ensure we see the latest data from other contexts
                    context.refreshAllObjects()
                    
                    print("🔄 BackgroundContextPool: About to execute operation")
                    let result = try operation(context)
                    print("✅ BackgroundContextPool: Operation completed successfully")
                    continuation.resume(returning: result)
                } catch {
                    print("❌ BackgroundContextPool: Operation failed with error: \(error)")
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
        
        let contextID = ObjectIdentifier(context)
        
        // Check if this is a pooled context safely
        let isPooledContext = queue.sync {
            inUseContexts.contains(contextID)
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
                    
                    // Refresh all objects to ensure we see the latest data from other contexts
                    context.refreshAllObjects()
                    
                    let result = try operation(context)
                    
                    // Check if there are changes to save
                    if context.hasChanges {
                        try context.save()
                        print("🔍 Background context saved successfully")
                        // No manual notification needed; Core Data posts didSave notifications automatically.
                    } else {
                        print("🔍 No changes to save in background context")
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
    
    /// Safely validate that an ObjectIdentifier corresponds to a valid context
    private func isValidContextIdentifier(_ contextID: ObjectIdentifier) -> Bool {
        // This is a safety check to prevent the member: selector error
        // by ensuring we only work with valid ObjectIdentifiers
        return queue.sync {
            inUseContexts.contains(contextID)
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
            request.relationshipKeyPathsForPrefetching = ["team", "routine"]  // Prefetch relationships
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
            return try context.fetch(request)
        }
    }
    
    /// Count entities for a specific team using a pooled background context
    func countForTeamInBackground(
        entityName: String,
        teamID: NSManagedObjectID
    ) async throws -> Int {
        print("🔄 BackgroundContextPool: Starting countForTeamInBackground for \(entityName)")
        return try await performWithBackgroundContext { context in
            print("🔄 BackgroundContextPool: Inside background context for \(entityName)")
            let request = NSFetchRequest<NSFetchRequestResult>(entityName: entityName)
            // Get the team object in the background context
            let teamInContext = context.object(with: teamID)
            request.predicate = NSPredicate(format: "team == %@", teamInContext)
            request.includesPropertyValues = false
            print("🔄 BackgroundContextPool: About to execute count query for \(entityName)")
            let result = try context.count(for: request)
            print("✅ BackgroundContextPool: Count query completed for \(entityName): \(result)")
            return result
        }
    }
    
    /// Count entities for a specific routine using a pooled background context
    func countForRoutineInBackground(
        entityName: String,
        routineID: NSManagedObjectID
    ) async throws -> Int {
        print("🔄 BackgroundContextPool: Starting countForRoutineInBackground for \(entityName)")
        return try await performWithBackgroundContext { context in
            print("🔄 BackgroundContextPool: Inside background context for routine \(entityName)")
            let request = NSFetchRequest<NSFetchRequestResult>(entityName: entityName)
            // Get the routine object in the background context
            let routineInContext = context.object(with: routineID)
            request.predicate = NSPredicate(format: "routine == %@", routineInContext)
            request.includesPropertyValues = false
            print("🔄 BackgroundContextPool: About to execute count query for routine \(entityName)")
            let result = try context.count(for: request)
            print("✅ BackgroundContextPool: Count query completed for routine \(entityName): \(result)")
            return result
        }
    }
}
