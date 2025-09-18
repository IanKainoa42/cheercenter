import Foundation
import CoreData
import SwiftUI

/// Service to manage single team selection and data loading
@MainActor
class TeamSelectionService: ObservableObject {
    static let shared = TeamSelectionService()
    
    @Published var selectedTeam: Team?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private var teamDataCache: [NSManagedObjectID: TeamData] = [:]
    
    private init() {}
    
    /// Select a team and load only its data
    func selectTeam(_ team: Team) {
        selectedTeam = team
        loadTeamDataIfNeeded(team)
    }
    
    /// Clear current team selection
    func clearSelection() {
        selectedTeam = nil
        // Keep cache for quick switching
    }
    
    /// Get cached data for current team
    var currentTeamData: TeamData? {
        guard let team = selectedTeam else { return nil }
        return teamDataCache[team.objectID]
    }
    
    private func loadTeamDataIfNeeded(_ team: Team) {
        // If already cached, return immediately
        if teamDataCache[team.objectID] != nil {
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let teamData = TeamData(team: team)
            
            DispatchQueue.main.async {
                self?.teamDataCache[team.objectID] = teamData
                self?.isLoading = false
            }
        }
    }
}

/// Cached data structure for a team
struct TeamData {
    let team: Team
    let athleteCount: Int
    let hasRoutine: Bool
    let practiceSessionCount: Int
    
    init(team: Team) {
        self.team = team
        self.athleteCount = team.athletes?.count ?? 0
        self.hasRoutine = team.routine != nil
        self.practiceSessionCount = team.practiceSessions?.count ?? 0
    }
}
