import CoreData
import Foundation
import SwiftUI

/// Service responsible for athlete CRUD operations and form management
@MainActor
class AthleteCRUDService: ObservableObject {
    @Published var newAthleteName = ""
    @Published var showingAddAthlete = false
    
    private var team: Team?
    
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
    
    private func performCoreDataOperationAndSave<T>(
        operation: @escaping (NSManagedObjectContext) throws -> T
    ) async throws -> T {
        // Use background context pool for thread safety
        return try await BackgroundContextPool.shared.performWithBackgroundContextAndSave(operation: operation)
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
