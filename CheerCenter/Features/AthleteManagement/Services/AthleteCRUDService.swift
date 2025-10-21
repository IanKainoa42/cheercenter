import CoreData
import Foundation
import SwiftUI

/// Service responsible for athlete CRUD operations and form management
@MainActor
class AthleteCRUDService: ObservableObject {
    @Published var newAthleteName = ""
    @Published var showingAddAthlete = false
    
    private var team: Team?
    private let context: NSManagedObjectContext
    
    nonisolated init(context: NSManagedObjectContext) {
        self.context = context
    }
    
    // Convenience initializer for production use (avoids triggering PersistenceController during tests)
    nonisolated     convenience init() {
        // Only access PersistenceController.shared when not in test mode
        guard !TestConfig.kIsRunningTests else {
            fatalError("AthleteCRUDService convenience initializer should not be used during tests. Use init(context:) instead.")
        }
        self.init(context: PersistenceController.shared.container.viewContext)
    }
    
    private var trimmedAthleteName: String {
        newAthleteName.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    var canSubmitAthlete: Bool {
        !trimmedAthleteName.isEmpty && team != nil
    }
    
    func setTeam(_ team: Team) {
        self.team = team
    }
    
    func prepareForAddAthlete() {
        newAthleteName = ""
        showingAddAthlete = false
    }
    
    func addAthlete() async throws -> Athlete {
        guard let team = team else {
            throw AthleteError.noTeamSelected
        }
        
        let name = trimmedAthleteName
        
        guard !name.isEmpty else {
            throw AthleteError.invalidName
        }
        
        return try await performCoreDataOperationAndSave(
            operation: { context in
                let athlete = Athlete(context: context)
                athlete.id = UUID()
                athlete.name = name
                athlete.team = context.object(with: team.objectID) as? Team
                return athlete
            }
        )
    }
    
    func deleteAthlete(_ athlete: Athlete) async throws {
        try await performCoreDataOperationAndSave(
            operation: { context in
                let athleteInContext = context.object(with: athlete.objectID)
                context.delete(athleteInContext)
                return ()
            }
        )
    }
    
    func resetForm() {
        newAthleteName = ""
        showingAddAthlete = false
    }
    
    // MARK: - Private Helpers
    
    /// Safely retrieves the persistent store coordinator from the main actor context
    private func getCoordinator() async -> NSPersistentStoreCoordinator? {
        await MainActor.run { context.persistentStoreCoordinator }
    }
    
    private func performCoreDataOperationAndSave<T>(
        operation: @escaping (NSManagedObjectContext) throws -> T
    ) async throws -> T {
        // Create background context from same coordinator as service's context for test isolation
        guard let coordinator = await getCoordinator() else {
            throw NSError(domain: "AthleteCRUDService", code: 1, userInfo: [NSLocalizedDescriptionKey: "No persistent store coordinator"])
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

// MARK: - Errors

enum AthleteError: LocalizedError {
    case noTeamSelected
    case invalidName
    
    var errorDescription: String? {
        switch self {
        case .noTeamSelected:
            return "No team selected"
        case .invalidName:
            return "Athlete name cannot be empty"
        }
    }
}
