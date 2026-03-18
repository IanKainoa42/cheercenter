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

        let objectID = try await performInBackgroundAndSave { context in
            let athlete = Athlete(context: context)
            athlete.id = UUID()
            athlete.name = trimmedName
            athlete.team = context.object(with: team.objectID) as? Team
            return athlete.objectID
        }

        // Re-fetch on the service's context so the caller gets a valid main-context object
        return try await MainActor.run {
            guard let athlete = context.object(with: objectID) as? Athlete else {
                throw CheerCenterError.coreDataError("Failed to retrieve newly created athlete")
            }
            return athlete
        }
    }

    /// Creates placeholder athletes so a planned roster can be converted into assignable profiles.
    /// - Parameters:
    ///   - count: Number of placeholder athletes to create.
    ///   - team: Team to add placeholders to.
    /// - Returns: Created athletes in the service context.
    func addPlaceholderAthletes(count: Int, to team: Team) async throws -> [Athlete] {
        guard count > 0 else { return [] }

        let objectIDs = try await performInBackgroundAndSave { context in
            guard let teamInContext = context.object(with: team.objectID) as? Team else {
                throw CheerCenterError.coreDataError("Team not found while creating placeholder athletes")
            }

            let existingNames = Set(
                (teamInContext.athletes?.allObjects as? [Athlete] ?? [])
                    .compactMap { $0.name?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
            )

            var reservedNames = existingNames
            var placeholderNumber = 1
            var createdObjectIDs: [NSManagedObjectID] = []
            createdObjectIDs.reserveCapacity(count)

            for _ in 0..<count {
                var candidateName: String
                repeat {
                    candidateName = "Athlete \(placeholderNumber)"
                    placeholderNumber += 1
                } while reservedNames.contains(candidateName.lowercased())

                let athlete = Athlete(context: context)
                athlete.id = UUID()
                athlete.name = candidateName
                athlete.team = teamInContext
                createdObjectIDs.append(athlete.objectID)
                reservedNames.insert(candidateName.lowercased())
            }

            return createdObjectIDs
        }

        return try await MainActor.run {
            try objectIDs.map { objectID in
                guard let athlete = context.object(with: objectID) as? Athlete else {
                    throw CheerCenterError.coreDataError("Failed to load placeholder athlete in main context")
                }
                return athlete
            }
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
