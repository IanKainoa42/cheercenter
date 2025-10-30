
import CoreData
import Foundation

/// Service responsible for routine CRUD operations.
@MainActor
class RoutineCRUDService {
    private let context: NSManagedObjectContext

    init(context: NSManagedObjectContext) {
        self.context = context
    }

    /// Creates a new routine for a given team.
    /// - Parameter team: The team to create the routine for.
    /// - Throws: An error if the routine creation or save fails.
    func createRoutine(for team: Team) async throws {
        try await performCoreDataOperationAndSave { context in
            let routine = Routine(context: context)
            routine.id = UUID()
            routine.name = "\(team.name ?? "New") Routine"
            routine.team = context.object(with: team.objectID) as? Team
        }
    }

    private func performCoreDataOperationAndSave<T>(
        operation: @escaping (NSManagedObjectContext) throws -> T
    ) async throws -> T {
        guard let coordinator = context.persistentStoreCoordinator else {
            throw NSError(domain: "RoutineCRUDService", code: 1, userInfo: [NSLocalizedDescriptionKey: "No persistent store coordinator"])
        }

        let backgroundContext = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
        backgroundContext.persistentStoreCoordinator = coordinator
        backgroundContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy

        return try await withCheckedThrowingContinuation { continuation in
            backgroundContext.perform {
                do {
                    let result = try operation(backgroundContext)
                    if backgroundContext.hasChanges {
                        try backgroundContext.save()
                    }
                    continuation.resume(returning: result)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
}
