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
    private let cacheValidityDuration: TimeInterval
    
    // MARK: - Initialization
    
    init(cacheValidityDuration: TimeInterval = 30.0) {
        self.cacheValidityDuration = cacheValidityDuration
        super.init()
    }
    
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
    
    /// Check if cache is stale and refresh if needed
    /// Returns true if data was refreshed, false if cache was still valid
    @discardableResult
    func refreshIfStale() -> Bool {
        guard let team = currentTeam else { return false }
        
        if shouldRefreshCache() {
            loadDataForTeam(team)
            return true
        }
        return false
    }
    
    /// Force refresh data regardless of cache validity
    func forceRefresh() {
        guard let team = currentTeam else { return }
        cacheTimestamp = nil // Invalidate cache
        loadDataForTeam(team)
    }
    
    /// Check if cache is currently stale
    var isCacheStale: Bool {
        return shouldRefreshCache()
    }
    
    /// Get time remaining until cache expires
    var cacheTimeRemaining: TimeInterval? {
        guard let timestamp = cacheTimestamp else { return nil }
        let elapsed = Date().timeIntervalSince(timestamp)
        let remaining = cacheValidityDuration - elapsed
        return max(0, remaining)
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
    
    // MARK: - Team Management
    
    /// Delete a team and all its associated data
    func deleteTeam(_ team: Team) async {
        do {
            try await performInBackgroundAndSave { context in
                let teamInContext = context.object(with: team.objectID)
                context.delete(teamInContext)
                return ()
            }
        } catch {
            setError("Failed to delete team: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Error Handling
    // Error handling is now provided by BaseCoreDataService
}
