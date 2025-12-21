//
//  BaseCoreDataService+Background.swift
//  CheerCenter
//
//  Created by Ian Richardson on 12/20/24.
//

@preconcurrency import CoreData

extension BaseCoreDataService {
    // MARK: - Background Context Creation
    
    /// Safely retrieves the persistent store coordinator from the main actor context
    /// - Returns: The persistent store coordinator, or nil if not available
    func getCoordinator() async -> NSPersistentStoreCoordinator? {
        await MainActor.run { context.persistentStoreCoordinator }
    }
    
    /// Create a background context from the same coordinator as this service's context
    /// This ensures test isolation - tests get contexts from test store, production gets from production store
    func createBackgroundContext() async throws -> NSManagedObjectContext {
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
    
    // MARK: - Background Operations
    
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
                try backgroundContext.save()
            }
            return result
        }
    }
}

