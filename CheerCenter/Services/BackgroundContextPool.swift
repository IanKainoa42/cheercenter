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
    
    
    private init() {
        // Get the coordinator from the main context
        self.coordinator = PersistenceController.shared.container.viewContext.persistentStoreCoordinator!
        
        // Proactively release pooled contexts on memory warnings
        #if canImport(UIKit)
        NotificationCenter.default.addObserver(
            forName: UIApplication.didReceiveMemoryWarningNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.clearPool()
        }
        #endif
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
                // Enable automatic merging to ensure data consistency
                context.automaticallyMergesChangesFromParent = true
                inUseContexts.insert(ObjectIdentifier(context))
                return context
            }
            
            // If pool is full, create a temporary context (fallback)
            let context = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
            context.persistentStoreCoordinator = coordinator
            context.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
            // Enable automatic merging to ensure data consistency
            context.automaticallyMergesChangesFromParent = true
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
                    // Safely reset the context
                    if context.hasChanges {
                        context.rollback()
                    }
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
                    // Ensure context is valid before performing operation
                    guard context.persistentStoreCoordinator != nil else {
                        throw NSError(domain: "BackgroundContextPool", code: 1, userInfo: [NSLocalizedDescriptionKey: "Context has no persistent store coordinator"])
                    }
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
                    // Ensure context is valid before performing operation
                    guard context.persistentStoreCoordinator != nil else {
                        throw NSError(domain: "BackgroundContextPool", code: 1, userInfo: [NSLocalizedDescriptionKey: "Context has no persistent store coordinator"])
                    }
                    
                    let result = try operation(context)
                    
                    // Check if there are changes to save
                    if context.hasChanges {
                        try context.save()
                        // No manual notification needed; Core Data posts didSave notifications automatically.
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
        queue.async(flags: .barrier) {
            for context in self.availableContexts {
                context.perform {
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
            request.returnsObjectsAsFaults = true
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
            request.returnsObjectsAsFaults = true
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
            request.returnsObjectsAsFaults = true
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
