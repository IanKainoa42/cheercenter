//
//  BackgroundTaskService.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation

/// Concrete implementation of AsyncDataServiceProtocol
/// Provides safe background task execution with proper context management
final class BackgroundTaskService: AsyncDataServiceProtocol {
    /// The managed object context used for Core Data operations
    let context: NSManagedObjectContext
    private let backgroundContextPool: BackgroundContextPool
    
    init(
        context: NSManagedObjectContext = PersistenceController.shared.container.viewContext,
        backgroundContextPool: BackgroundContextPool = BackgroundContextPool.shared
    ) {
        self.context = context
        self.backgroundContextPool = backgroundContextPool
    }
    
    // MARK: - DataServiceProtocol Implementation
    
    func save() throws {
        try context.save()
    }
    
    func rollback() {
        context.rollback()
    }
    
    func refresh<T: NSManagedObject>(_ object: T) {
        context.refresh(object, mergeChanges: true)
    }
    
    // MARK: - AsyncDataServiceProtocol Implementation
    
    func performInBackground<T>(_ operation: @escaping () throws -> T) async throws -> T {
        try await Task.detached { try operation() }.value
    }
    
    func performWithBackgroundContext<T>(_ operation: @escaping (NSManagedObjectContext) throws -> T) async throws -> T {
        try await backgroundContextPool.performWithBackgroundContext { context in
            try operation(context)
        }
    }
}
