import CoreData
import Foundation
import SwiftUI

/// Base service that provides common Core Data operations and patterns
@MainActor
class BaseCoreDataService: ObservableObject {
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    let context: NSManagedObjectContext
    
    init(context: NSManagedObjectContext = PersistenceController.shared.container.viewContext) {
        self.context = context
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
        let request = NSFetchRequest<T>(entityName: entityName)
        request.predicate = predicate
        request.sortDescriptors = sortDescriptors
        
        return try fetchContext.fetch(request)
    }
    
    /// Fetch with background context for performance
    func fetchInBackground<T: NSManagedObject>(
        entityName: String,
        predicate: NSPredicate? = nil,
        sortDescriptors: [NSSortDescriptor] = []
    ) async throws -> [T] {
        let backgroundContext = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
        backgroundContext.persistentStoreCoordinator = context.persistentStoreCoordinator
        
        nonisolated(unsafe) let capturedPredicate = predicate
        nonisolated(unsafe) let capturedSortDescriptors = sortDescriptors
        
        return try await withCheckedThrowingContinuation { continuation in
            backgroundContext.perform {
                do {
                    let request = NSFetchRequest<T>(entityName: entityName)
                    request.predicate = capturedPredicate
                    request.sortDescriptors = capturedSortDescriptors
                    let results = try backgroundContext.fetch(request)
                    continuation.resume(returning: results)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    /// Save context with error handling
    func saveContext(_ context: NSManagedObjectContext? = nil) throws {
        let saveContext = context ?? self.context
        try saveContext.save()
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
        team: Team,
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
    func fetchForTeamInBackground<T: NSManagedObject>(
        entityName: String,
        team: Team,
        sortDescriptors: [NSSortDescriptor] = []
    ) async throws -> [T] {
        let predicate = NSPredicate(format: "team == %@", team)
        return try await fetchInBackground(
            entityName: entityName,
            predicate: predicate,
            sortDescriptors: sortDescriptors
        )
    }
    
    /// Fetch entities for a specific routine
    func fetchForRoutine<T: NSManagedObject>(
        entityName: String,
        routine: Routine,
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

    /// Count entities for a specific team using a background context
    func countForTeam(
        entityName: String,
        teamID: NSManagedObjectID
    ) async throws -> Int {
        let backgroundContext = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
        backgroundContext.persistentStoreCoordinator = context.persistentStoreCoordinator

        return try await withCheckedThrowingContinuation { continuation in
            backgroundContext.perform {
                do {
                    let request = NSFetchRequest<NSFetchRequestResult>(entityName: entityName)
                    let teamInContext = backgroundContext.object(with: teamID)
                    request.predicate = NSPredicate(format: "team == %@", teamInContext)
                    let count = try backgroundContext.count(for: request)
                    continuation.resume(returning: count)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    /// Count entities for a specific routine using a background context
    func countForRoutine(
        entityName: String,
        routineID: NSManagedObjectID
    ) async throws -> Int {
        let backgroundContext = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
        backgroundContext.persistentStoreCoordinator = context.persistentStoreCoordinator

        return try await withCheckedThrowingContinuation { continuation in
            backgroundContext.perform {
                do {
                    let request = NSFetchRequest<NSFetchRequestResult>(entityName: entityName)
                    let routineInContext = backgroundContext.object(with: routineID)
                    request.predicate = NSPredicate(format: "routine == %@", routineInContext)
                    let count = try backgroundContext.count(for: request)
                    continuation.resume(returning: count)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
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
    
    // MARK: - Background Context Operations
    
    /// Perform operation in background context
    func performInBackground<T>(
        operation: @escaping (NSManagedObjectContext) throws -> T
    ) async throws -> T {
        let backgroundContext = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
        backgroundContext.persistentStoreCoordinator = context.persistentStoreCoordinator
        
        nonisolated(unsafe) let capturedOperation = operation
        
        return try await withCheckedThrowingContinuation { continuation in
            backgroundContext.perform {
                do {
                    let result = try capturedOperation(backgroundContext)
                    continuation.resume(returning: result)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    /// Perform operation in background context and save
    func performInBackgroundAndSave<T>(
        operation: @escaping (NSManagedObjectContext) throws -> T
    ) async throws -> T {
        let backgroundContext = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
        backgroundContext.persistentStoreCoordinator = context.persistentStoreCoordinator
        
        nonisolated(unsafe) let capturedOperation = operation
        
        return try await withCheckedThrowingContinuation { continuation in
            backgroundContext.perform {
                do {
                    let result = try capturedOperation(backgroundContext)
                    try backgroundContext.save()
                    continuation.resume(returning: result)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
}

// MARK: - Common Fetch Request Builders

extension BaseCoreDataService {
    /// Build a fetch request for athletes of a team
    func buildAthleteFetchRequest(for team: Team, sortBy name: Bool = true) -> NSFetchRequest<Athlete> {
        let request = NSFetchRequest<Athlete>(entityName: "Athlete")
        request.predicate = NSPredicate(format: "team == %@", team)
        if name {
            request.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
        }
        return request
    }
    
    /// Build a fetch request for practice sessions of a team
    func buildPracticeSessionFetchRequest(for team: Team) -> NSFetchRequest<PracticeSession> {
        let request = NSFetchRequest<PracticeSession>(entityName: "PracticeSession")
        request.predicate = NSPredicate(format: "team == %@", team)
        request.sortDescriptors = [NSSortDescriptor(keyPath: \PracticeSession.date, ascending: false)]
        return request
    }
    
    /// Build a fetch request for skills of a routine
    func buildSkillFetchRequest(for routine: Routine) -> NSFetchRequest<Skill> {
        let request = NSFetchRequest<Skill>(entityName: "Skill")
        request.predicate = NSPredicate(format: "routine == %@", routine)
        request.sortDescriptors = [
            NSSortDescriptor(keyPath: \Skill.sectionOrder, ascending: true),
            NSSortDescriptor(keyPath: \Skill.name, ascending: true)
        ]
        return request
    }
    
    /// Build a fetch request for stunt groups of a team
    func buildStuntGroupFetchRequest(for team: Team) -> NSFetchRequest<StuntGroup> {
        let request = NSFetchRequest<StuntGroup>(entityName: "StuntGroup")
        request.predicate = NSPredicate(format: "team == %@", team)
        request.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
        return request
    }
}
