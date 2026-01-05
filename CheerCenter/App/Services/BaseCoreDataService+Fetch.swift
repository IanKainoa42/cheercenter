//
//  BaseCoreDataService+Fetch.swift
//  CheerCenter
//
//  Created by Ian Richardson on 12/20/24.
//

@preconcurrency import CoreData

extension BaseCoreDataService {
    // MARK: - Generic Fetch Operations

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
        request.returnsObjectsAsFaults = false

        let result: [T]
        do {
            result = try await fetchContext.perform {
                try fetchContext.fetch(request)
            }
        } catch {
            throw self.createError(
                code: .entityNotFound,
                message: "Fetch failed for '\(entityName)': \(error.localizedDescription)"
            )
        }
        return result
    }

    /// Fetch entities with a compound predicate combining multiple conditions
    /// - Parameters:
    ///   - entityName: The Core Data entity name to fetch
    ///   - predicates: Array of predicates to combine with AND
    ///   - sortDescriptors: Optional sort descriptors for ordering results
    ///   - context: Optional context to use for the fetch operation
    /// - Returns: Array of fetched objects matching all predicates
    func fetchWithCompoundPredicate<T: NSManagedObject>(
        entityName: String,
        predicates: [NSPredicate],
        sortDescriptors: [NSSortDescriptor] = [],
        context: NSManagedObjectContext? = nil
    ) async throws -> [T] {
        let compoundPredicate = NSCompoundPredicate(andPredicateWithSubpredicates: predicates)
        return try await fetch(
            entityName: entityName,
            predicate: compoundPredicate,
            sortDescriptors: sortDescriptors,
            context: context
        )
    }

    /// Fetch all entities of a given type
    /// - Parameters:
    ///   - entityName: The Core Data entity name to fetch
    ///   - sortDescriptors: Optional sort descriptors for ordering results
    ///   - context: Optional context to use for the fetch operation
    /// - Returns: Array of all entities of type T
    func fetchAll<T: NSManagedObject>(
        entityName: String,
        sortDescriptors: [NSSortDescriptor] = [],
        context: NSManagedObjectContext? = nil
    ) async throws -> [T] {
        return try await fetch(
            entityName: entityName,
            predicate: nil,
            sortDescriptors: sortDescriptors,
            context: context
        )
    }

    /// Fetch first entity matching predicate
    /// - Parameters:
    ///   - entityName: The Core Data entity name to fetch
    ///   - predicate: Predicate for filtering results
    ///   - context: Optional context to use for the fetch operation
    /// - Returns: First matching entity or nil
    func fetchFirst<T: NSManagedObject>(
        entityName: String,
        predicate: NSPredicate,
        context: NSManagedObjectContext? = nil
    ) async throws -> T? {
        let results: [T] = try await fetch(
            entityName: entityName,
            predicate: predicate,
            sortDescriptors: [],
            context: context
        )
        return results.first
    }
}

// MARK: - Team-specific Fetch Operations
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
        sortDescriptors: [NSSortDescriptor] = [],
        relationshipKeyPathsForPrefetching: [String] = []
    ) async throws -> [T] {
        guard let coordinator = await getCoordinator() else {
            throw createError(code: .contextSaveFailed, message: "No persistent store coordinator")
        }

        let backgroundContext = NSManagedObjectContext(
            concurrencyType: .privateQueueConcurrencyType)
        backgroundContext.persistentStoreCoordinator = coordinator
        backgroundContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy

        // Capture objectID to avoid Sendable issues
        let teamObjectID = team.objectID
        nonisolated(unsafe) let unsafeSortDescriptors = sortDescriptors
        nonisolated(unsafe) let unsafeRelationshipKeyPaths = relationshipKeyPathsForPrefetching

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
                    // Include team relationship to ensure it's loaded in background context, plus any requested relationships
                    var prefetchPaths = ["team"]
                    prefetchPaths.append(contentsOf: unsafeRelationshipKeyPaths)
                    request.relationshipKeyPathsForPrefetching = prefetchPaths
                    let results = try backgroundContext.fetch(request)
                    continuation.resume(returning: results)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    /// Fetch entities in background with predicate
    /// Uses Object ID transfer to ensure thread safety
    func fetchInBackground<T: NSManagedObject>(
        entityName: String,
        predicate: NSPredicate? = nil,
        sortDescriptors: [NSSortDescriptor] = []
    ) async throws -> [T] {
        let backgroundContext = try await createBackgroundContext()
        // Use FetchRequestData to safely pass non-sendable types
        let requestData = FetchRequestData(
            entityName: entityName,
            predicate: predicate,
            sortDescriptors: sortDescriptors
        )

        // 1. Fetch ObjectIDs in background
        let objectIDs = try await backgroundContext.perform {
            let request = NSFetchRequest<NSManagedObjectID>(entityName: requestData.entityName)
            request.resultType = .managedObjectIDResultType
            request.predicate = requestData.predicate
            request.sortDescriptors = requestData.sortDescriptors
            request.fetchBatchSize = Constants.fetchBatchSize

            return try backgroundContext.fetch(request)
        }

        // 2. Materialize objects in the main context (or service context)
        // This ensures the returned objects are valid for the caller's context
        let mainContext = self.context
        return await mainContext.perform {
            var results: [T] = []
            for objectID in objectIDs {
                if let object = try? mainContext.existingObject(with: objectID) as? T {
                    results.append(object)
                }
            }
            return results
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

        let backgroundContext = NSManagedObjectContext(
            concurrencyType: .privateQueueConcurrencyType)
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

        let backgroundContext = NSManagedObjectContext(
            concurrencyType: .privateQueueConcurrencyType)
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

    /// Count all entities of a type on a background thread
    func countAll(entityName: String) async throws -> Int {
        return try await count(entityName: entityName, predicate: nil)
    }
}
