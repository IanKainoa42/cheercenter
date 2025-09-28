import Foundation
import CoreData
import SwiftUI

/// Centralized manager for team context and validation
@MainActor
class TeamContextManager: ObservableObject {
    static let shared = TeamContextManager()
    
    @Published private(set) var currentTeam: Team?
    @Published private(set) var isTeamContextValid = true
    
    private init() {}
    
    /// Set the current team context
    func setCurrentTeam(_ team: Team?) {
        currentTeam = team
        validateTeamContext()
    }
    
    /// Get the current team context
    var team: Team? {
        return currentTeam
    }
    
    /// Validate that the current team context is valid
    private func validateTeamContext() {
        isTeamContextValid = currentTeam != nil
    }
    
    /// Ensure all data operations are scoped to the current team
    func ensureTeamScopedOperation<T>(_ operation: @escaping (Team) -> T) -> T? {
        guard let team = currentTeam else {
            print("⚠️ TeamContextManager: No team selected for operation")
            return nil
        }
        return operation(team)
    }
    
    /// Get team-filtered athletes for the current team
    func getTeamAthletes() -> FetchRequest<Athlete> {
        return CoreDataRequestBuilder.createAthleteFetchRequest(for: currentTeam)
    }
    
    /// Validate that athletes belong to the current team
    func validateAthletesBelongToCurrentTeam(_ athletes: [Athlete]) -> Bool {
        guard let currentTeam = currentTeam else { return false }
        return CoreDataRequestBuilder.validateTeamFiltering(athletes: athletes, expectedTeam: currentTeam)
    }
    
    /// Clear team context (useful for testing or logout scenarios)
    func clearTeamContext() {
        currentTeam = nil
        isTeamContextValid = false
    }
}

struct TeamContextKey: @MainActor EnvironmentKey {
    @MainActor static let defaultValue = TeamContextManager.shared
}

extension EnvironmentValues {
    @MainActor
    var teamContext: TeamContextManager {
        get { self[TeamContextKey.self] }
        set { self[TeamContextKey.self] = newValue }
    }
}

