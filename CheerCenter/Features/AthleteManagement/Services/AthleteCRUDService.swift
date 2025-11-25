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

    init(context: NSManagedObjectContext) {
        self.context = context
    }

    // Convenience initializer for production use (avoids triggering PersistenceController during tests)
    convenience init() {
        // Only access PersistenceController.shared when not in test mode
        guard !TestConfig.kIsRunningTests else {
            fatalError(
                "AthleteCRUDService convenience initializer should not be used during tests. Use init(context:) instead."
            )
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

    /// Adds a new athlete to the current team
    /// - Returns: The newly created Athlete object
    /// - Throws:
    ///   - `AthleteError.noTeamSelected` if no team is currently selected
    ///   - `AthleteError.invalidName` if the athlete name is empty or invalid
    ///   - `CoreDataError.saveFailed` if the Core Data save operation fails
    func addAthlete() async throws -> Athlete {
        guard let team = team else {
            throw AthleteError.noTeamSelected
        }

        let name = trimmedAthleteName

        guard !name.isEmpty else {
            throw AthleteError.invalidName
        }

        // Check for duplicates
        let athletes = team.athletes?.allObjects as? [Athlete] ?? []
        let isDuplicate = athletes.contains { athlete in
            (athlete.name ?? "").caseInsensitiveCompare(name) == .orderedSame
        }

        if isDuplicate {
            throw AthleteError.duplicateName
        }

        AppLogger.info(
            "AthleteCRUDService: Adding athlete \(newAthleteName) to team \(team.name ?? "Unknown")",
            category: .business)
        return try await performCoreDataOperationAndSave { context in
            let athlete = Athlete(context: context)
            athlete.id = UUID()
            athlete.name = name
            athlete.team = context.object(with: team.objectID) as? Team
            return athlete
        }
    }

    /// Deletes an athlete from the database
    /// - Parameter athlete: The athlete object to delete
    /// - Throws:
    ///   - `CoreDataError.saveFailed` if the Core Data save operation fails
    ///   - `CoreDataError.contextNotFound` if the context is invalid
    func deleteAthlete(_ athlete: Athlete) async throws {
        try await performCoreDataOperationAndSave { context in
            let athleteInContext = context.object(with: athlete.objectID)
            context.delete(athleteInContext)
            return ()
        }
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
            AppLogger.error(
                "AthleteCRUDService: No persistent store coordinator found.", category: .coreData)
            throw NSError(
                domain: "AthleteCRUDService", code: 1,
                userInfo: [NSLocalizedDescriptionKey: "No persistent store coordinator"])
        }

        let backgroundContext = NSManagedObjectContext(
            concurrencyType: .privateQueueConcurrencyType)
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
    case duplicateName

    var errorDescription: String? {
        switch self {
        case .noTeamSelected:
            return "No team selected"
        case .invalidName:
            return "Athlete name cannot be empty"
        case .duplicateName:
            return "An athlete with this name already exists on the team"
        }
    }
}
