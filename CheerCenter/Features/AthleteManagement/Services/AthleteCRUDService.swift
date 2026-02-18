import CoreData
import Foundation

/// Service responsible for athlete CRUD operations
class AthleteCRUDService: BaseCoreDataService {
    // Inherits context and all Core Data operations from BaseCoreDataService

    /// Adds a new athlete to the specified team
    /// - Parameters:
    ///   - name: The athlete's name (will be trimmed of whitespace)
    ///   - team: The team to add the athlete to
    /// - Returns: The newly created Athlete object
    /// - Throws:
    ///   - `AthleteError.invalidName` if the athlete name is empty or invalid
    ///   - `AthleteError.forbiddenName` if the athlete name is a default value like "Athlete" or "New Athlete"
    ///   - `AthleteError.duplicateName` if an athlete with this name already exists on the team
    ///   - `CoreDataError.saveFailed` if the Core Data save operation fails
    func addAthlete(name: String, to team: Team) async throws -> Athlete {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedName.isEmpty else {
            throw AthleteError.invalidName
        }

        // Validate against forbidden names
        let forbiddenNames = ["athlete", "new athlete"]
        if forbiddenNames.contains(trimmedName.lowercased()) {
            throw AthleteError.forbiddenName
        }

        // Check for duplicates
        let athletes = team.athletes?.allObjects as? [Athlete] ?? []
        let isDuplicate = athletes.contains { athlete in
            (athlete.name ?? "").caseInsensitiveCompare(trimmedName) == .orderedSame
        }

        if isDuplicate {
            throw AthleteError.duplicateName
        }

        AppLogger.info(
            "AthleteCRUDService: Adding new athlete to team [Redacted]",
            category: .business)

        let backgroundAthlete = try await performInBackgroundAndSave { context in
            let athlete = Athlete(context: context)
            athlete.id = UUID()
            athlete.name = trimmedName
            athlete.team = context.object(with: team.objectID) as? Team
            return athlete
        }

        // Re-fetch on the service's context so the caller gets a valid main-context object
        let objectID = backgroundAthlete.objectID
        return try await MainActor.run {
            guard let athlete = context.object(with: objectID) as? Athlete else {
                throw CheerCenterError.coreDataError("Failed to retrieve newly created athlete")
            }
            return athlete
        }
    }

    /// Deletes an athlete from the database
    /// - Parameter athlete: The athlete object to delete
    /// - Throws:
    ///   - `CoreDataError.saveFailed` if the Core Data save operation fails
    ///   - `CoreDataError.contextNotFound` if the context is invalid
    func deleteAthlete(_ athlete: Athlete) async throws {
        try await performInBackgroundAndSave { context in
            let athleteInContext = context.object(with: athlete.objectID)
            context.delete(athleteInContext)
            return ()
        }
    }
}

// MARK: - Errors

enum AthleteError: LocalizedError {
    case noTeamSelected
    case invalidName
    case forbiddenName
    case duplicateName

    var errorDescription: String? {
        switch self {
        case .noTeamSelected:
            return "No team selected"
        case .invalidName:
            return "Athlete name cannot be empty"
        case .forbiddenName:
            return "Please enter a specific name instead of 'Athlete' or 'New Athlete'"
        case .duplicateName:
            return "An athlete with this name already exists on the team"
        }
    }
}
