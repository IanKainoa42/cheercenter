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
        message
    }
}

// MARK: - Timeout Utility

func withTimeout<T>(seconds: TimeInterval, operation: @escaping () async throws -> T) async throws -> T {
    try await withThrowingTaskGroup(of: T.self) { group in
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
            await refreshTeamCountsAsync(for: team)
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
        shouldRefreshCache()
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
        AppConfiguration.RoutineStatus.color(for: skillCount)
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
