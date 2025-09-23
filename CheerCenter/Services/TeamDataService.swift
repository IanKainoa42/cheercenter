import CoreData
import Foundation
import SwiftUI

@MainActor
class TeamDataService: BaseCoreDataService {
    @Published private(set) var athleteCount: Int = 0
    @Published private(set) var sessionCount: Int = 0
    @Published private(set) var skillCount: Int = 0
    
    private var currentTeam: Team?
    private var cacheTimestamp: Date?
    private let cacheValidityDuration: TimeInterval = 30 // 30 seconds
    
    func loadDataForTeam(_ team: Team) {
        // Check if we need to refresh data
        guard currentTeam?.id != team.id || shouldRefreshCache() else {
            return
        }
        
        currentTeam = team
        setLoading(true)
        
        Task {
            do {
                let teamID = team.objectID
                let fetchedAthleteCount = try await countForTeam(
                    entityName: "Athlete",
                    teamID: teamID
                )
                let fetchedSessionCount = try await countForTeam(
                    entityName: "PracticeSession",
                    teamID: teamID
                )
                var fetchedSkillCount = 0
                if let routine = team.routine {
                    fetchedSkillCount = try await countForRoutine(
                        entityName: "Skill",
                        routineID: routine.objectID
                    )
                }
                
                await MainActor.run {
                    self.athleteCount = fetchedAthleteCount
                    self.sessionCount = fetchedSessionCount
                    self.skillCount = fetchedSkillCount
                    self.setLoading(false)
                    self.cacheTimestamp = Date()
                }
            } catch {
                await MainActor.run {
                    self.setError("Failed to load team data: \(error.localizedDescription)")
                }
            }
        }
    }
    
    func refreshData() {
        guard let team = currentTeam else { return }
        loadDataForTeam(team)
    }
    
    private func shouldRefreshCache() -> Bool {
        guard let timestamp = cacheTimestamp else { return true }
        return Date().timeIntervalSince(timestamp) > cacheValidityDuration
    }
    
    var routineStatusColor: Color {
        if skillCount == 0 {
            return .gray
        } else if skillCount >= 20 {
            return .green
        } else if skillCount >= 10 {
            return .orange
        } else {
            return .red
        }
    }
    
    // MARK: - Error Handling
    // Error handling is now provided by BaseCoreDataService
}
