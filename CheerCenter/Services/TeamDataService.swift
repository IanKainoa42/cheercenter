import CoreData
import Foundation
import SwiftUI

// MARK: - Timeout Error

struct TimeoutError: Error {
    let message: String
    
    init(_ message: String = "Operation timed out") {
        self.message = message
    }
    
    var localizedDescription: String {
        return message
    }
}

// MARK: - Timeout Utility

func withTimeout<T>(seconds: TimeInterval, operation: @escaping () async throws -> T) async throws -> T {
    return try await withThrowingTaskGroup(of: T.self) { group in
        // Add the main operation
        group.addTask {
            try await operation()
        }
        
        // Add the timeout task
        group.addTask {
            try await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            throw TimeoutError("Operation timed out after \(seconds) seconds")
        }
        
        // Return the first completed task result
        guard let result = try await group.next() else {
            throw TimeoutError("No result returned")
        }
        
        // Cancel remaining tasks
        group.cancelAll()
        
        return result
    }
}

@MainActor
class TeamDataService: BaseCoreDataService {
    @Published private(set) var athleteCount: Int = 0
    @Published private(set) var sessionCount: Int = 0
    @Published private(set) var skillCount: Int = 0
    
    private var currentTeam: Team?
    private var cacheTimestamp: Date?
    private let cacheValidityDuration: TimeInterval
    
    // Flag to use direct relationship access instead of Core Data queries
    // Set to true to bypass potential Core Data hanging issues
    private let useDirectLoading = true
    
    // MARK: - Initialization
    
    init(cacheValidityDuration: TimeInterval = AppConfiguration.Cache.validityDuration) {
        self.cacheValidityDuration = cacheValidityDuration
        super.init()
    }
    
    func loadDataForTeam(_ team: Team) {
        // Check if we need to refresh data
        guard currentTeam?.id != team.id || shouldRefreshCache() else {
            print("ℹ️ TeamDataService: Cache still valid, skipping load for team \(team.name ?? "Unknown")")
            return
        }
        
        print("🔄 TeamDataService: Starting loadDataForTeam for team \(team.name ?? "Unknown")")
        
        // Use direct loading if flag is set to avoid Core Data hanging issues
        if useDirectLoading {
            loadDataForTeamDirect(team)
            return
        }
        
        currentTeam = team
        setLoading(true)
        
        Task {
            print("🔄 TeamDataService: Task started, setting up defer block")
            // Always clear loading at the end of this task, regardless of success/failure/cancellation
            defer {
                print("🔄 TeamDataService: Defer block executing, clearing loading state")
                Task { @MainActor in
                    self.setLoading(false)
                    print("✅ TeamDataService: Loading state cleared")
                }
            }
            
            do {
                // Use timeout and fallback mechanisms for each count operation
                print("🔄 TeamDataService: Starting athlete count for team \(team.name ?? "Unknown")")
                let fetchedAthleteCount = try await withTimeout(seconds: 5) {
                    try await self.countForTeam(entityName: "Athlete", team: team)
                }
                print("✅ TeamDataService: Athlete count completed: \(fetchedAthleteCount)")
                
                print("🔄 TeamDataService: Starting session count for team \(team.name ?? "Unknown")")
                let fetchedSessionCount = try await withTimeout(seconds: 5) {
                    try await self.countForTeam(entityName: "PracticeSession", team: team)
                }
                print("✅ TeamDataService: Session count completed: \(fetchedSessionCount)")
                
                var fetchedSkillCount = 0
                if let routine = team.routine {
                    print("🔄 TeamDataService: Starting skill count for routine")
                    fetchedSkillCount = try await withTimeout(seconds: 5) {
                        try await self.countForRoutine(entityName: "Skill", routine: routine)
                    }
                    print("✅ TeamDataService: Skill count completed: \(fetchedSkillCount)")
                } else {
                    print("ℹ️ TeamDataService: No routine found for team, skill count = 0")
                }

                await MainActor.run {
                    self.athleteCount = fetchedAthleteCount
                    self.sessionCount = fetchedSessionCount
                    self.skillCount = fetchedSkillCount
                    self.cacheTimestamp = Date()
                }
            } catch {
                // Fallback to direct relationship counting if Core Data queries fail
                await MainActor.run {
                    print("⚠️ Core Data count operations failed, using fallback method: \(error)")
                }
                
                do {
                    print("🔄 TeamDataService: Using fallback counting method")
                    let fallbackAthleteCount = team.athletes?.count ?? 0
                    let fallbackSessionCount = team.practiceSessions?.count ?? 0
                    let fallbackSkillCount = team.routine?.skills?.count ?? 0
                    
                    print("✅ TeamDataService: Fallback counts - Athletes: \(fallbackAthleteCount), Sessions: \(fallbackSessionCount), Skills: \(fallbackSkillCount)")
                    
                    await MainActor.run {
                        self.athleteCount = fallbackAthleteCount
                        self.sessionCount = fallbackSessionCount
                        self.skillCount = fallbackSkillCount
                        self.cacheTimestamp = Date()
                        // Clear any previous error since fallback succeeded
                        self.clearError()
                    }
                } catch {
                    await MainActor.run {
                        // Provide more specific error messages
                        if error is TimeoutError {
                            self.setError("Team data loading timed out. Please try again.")
                        } else {
                            self.setError("Failed to load team data: \(error.localizedDescription)")
                        }
                    }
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
        return AppConfiguration.RoutineStatus.color(for: skillCount)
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
    
    /// Force clear loading state - useful for debugging or recovery
    func forceClearLoading() {
        setLoading(false)
    }
    
    /// Reset all counts to zero - useful for debugging or recovery
    func resetCounts() {
        athleteCount = 0
        sessionCount = 0
        skillCount = 0
        cacheTimestamp = nil
    }
    
    /// Load data using direct relationship access (bypasses Core Data queries)
    func loadDataForTeamDirect(_ team: Team) {
        print("🔄 TeamDataService: Using direct relationship loading for team \(team.name ?? "Unknown")")
        
        // Ensure we're not in a loading state
        setLoading(false)
        currentTeam = team
        
        // Use direct relationship access - much faster and more reliable
        let directAthleteCount = team.athletes?.count ?? 0
        let directSessionCount = team.practiceSessions?.count ?? 0
        let directSkillCount = team.routine?.skills?.count ?? 0
        
        print("✅ TeamDataService: Direct counts - Athletes: \(directAthleteCount), Sessions: \(directSessionCount), Skills: \(directSkillCount)")
        
        // Update immediately on main thread - no async needed for direct access
        self.athleteCount = directAthleteCount
        self.sessionCount = directSessionCount
        self.skillCount = directSkillCount
        self.cacheTimestamp = Date()
        // Ensure loading state is cleared
        self.setLoading(false)
        print("✅ TeamDataService: Direct loading completed - isLoading: \(self.isLoading)")
    }
}
