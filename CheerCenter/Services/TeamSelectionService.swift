import Foundation
import CoreData
import SwiftUI

/// Unified service to manage team selection, context validation, and data loading
/// Single source of truth for team selection across the entire app
@MainActor
class TeamManager: ObservableObject {
    static let shared = TeamManager()
    
    // MARK: - Published Properties
    @Published var selectedTeam: Team?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    // MARK: - Computed Properties
    /// Derives team context validity from selectedTeam != nil
    var isTeamContextValid: Bool {
        return selectedTeam != nil
    }
    
    // MARK: - Private Properties
    private var teamDataCache: [NSManagedObjectID: TeamData] = [:]
    private var coreDataObserver: NSObjectProtocol?
    
    private init() {
        // Delay Core Data observer setup to prevent crashes during initialization
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.setupCoreDataObserver()
        }
    }
    
    deinit {
        if let observer = coreDataObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }
    
    // MARK: - Public API
    /// Set the current team (main public interface)
    func setTeam(_ team: Team?) {
        if let team = team {
            // Validate the team object before setting it
            guard CoreDataSafetyUtils.isValidObject(team) else {
                print("⚠️ Warning: Attempted to set invalid team object")
                selectedTeam = nil
                return
            }
            selectedTeam = team
            loadTeamDataIfNeeded(team)
        } else {
            selectedTeam = nil
        }
    }
    
    /// Clear current team selection
    func clearSelection() {
        selectedTeam = nil
    }
    
    // MARK: - Backward Compatibility API
    /// Set the current team context (backward compatibility)
    func setCurrentTeam(_ team: Team?) {
        setTeam(team)
    }
    
    /// Get the current team context (backward compatibility)
    var team: Team? {
        return selectedTeam
    }
    
    /// Get the current team (alias for selectedTeam)
    var currentTeam: Team? {
        return selectedTeam
    }
    
    
    /// Ensure all data operations are scoped to the current team
    func ensureTeamScopedOperation<T>(_ operation: @escaping (Team) -> T) -> T? {
        guard let team = selectedTeam else {
            print("⚠️ TeamManager: No team selected for operation")
            return nil
        }
        return operation(team)
    }
    
    /// Get team-filtered athletes for the current team
    func getTeamAthletes() -> FetchRequest<Athlete> {
        return CoreDataRequestBuilder.createAthleteFetchRequest(for: selectedTeam)
    }
    
    /// Validate that athletes belong to the current team
    func validateAthletesBelongToCurrentTeam(_ athletes: [Athlete]) -> Bool {
        guard let currentTeam = selectedTeam else { return false }
        return CoreDataRequestBuilder.validateAthletesBelongToTeam(athletes: athletes, expectedTeam: currentTeam)
    }
    
    /// Clear team context (useful for testing or logout scenarios)
    func clearTeamContext() {
        clearSelection()
    }
    
    /// Refresh team context validation (useful when app becomes active)
    func refreshTeamContextValidation() {
        // If team is no longer valid, clear the selection to prevent ghost object usage
        if !isTeamContextValid {
            print("⚠️ TeamManager: Selected team is no longer valid, clearing selection")
            clearSelection()
        }
    }
    
    // MARK: - Core Data Change Observation
    
    /// Setup Core Data change observer to refresh UI when data changes
    private func setupCoreDataObserver() {
        coreDataObserver = NotificationCenter.default.addObserver(
            forName: .NSManagedObjectContextObjectsDidChange,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            Task { @MainActor in
                await self?.handleCoreDataChange(notification)
            }
        }
    }
    
    /// Handle Core Data changes and refresh relevant data
    private func handleCoreDataChange(_ notification: Notification) async {
        guard let userInfo = notification.userInfo else {
            return
        }
        
        // Check if the current team or its related data has changed
        let insertedObjects = userInfo[NSInsertedObjectsKey] as? Set<NSManagedObject> ?? []
        let updatedObjects = userInfo[NSUpdatedObjectsKey] as? Set<NSManagedObject> ?? []
        let deletedObjects = userInfo[NSDeletedObjectsKey] as? Set<NSManagedObject> ?? []
        
        let allChangedObjects = insertedObjects.union(updatedObjects).union(deletedObjects)
        
        // Check if any changes affect the current team or its athletes
        let shouldRefresh = allChangedObjects.contains { object in
            // Use safe Core Data access to prevent crashes during initialization
            do {
                // Direct team changes
                if let team = object as? Team, team == selectedTeam {
                    return true
                }
                
                // Athlete changes that belong to current team
                if let athlete = object as? Athlete {
                    // Safely access the team relationship
                    let athleteTeam = athlete.value(forKey: "team") as? Team
                    if athleteTeam == selectedTeam {
                        return true
                    }
                }
                
                // Routine changes that belong to current team
                if let routine = object as? Routine {
                    // Safely access the team relationship
                    let routineTeam = routine.value(forKey: "team") as? Team
                    if routineTeam == selectedTeam {
                        return true
                    }
                }
                
                // Practice session changes that belong to current team
                if let practiceSession = object as? PracticeSession {
                    // Safely access the team relationship
                    let practiceTeam = practiceSession.value(forKey: "team") as? Team
                    if practiceTeam == selectedTeam {
                        return true
                    }
                }
                
                return false
            } catch {
                // If there's any error accessing relationships, don't refresh
                // This prevents crashes during Core Data initialization
                print("⚠️ TeamManager: Error accessing Core Data relationships: \(error)")
                return false
            }
        }
        
        if shouldRefresh {
            // Clear cached data for the current team to force refresh
            if let team = selectedTeam {
                teamDataCache.removeValue(forKey: team.objectID)
            }
            
            // Trigger UI update
            objectWillChange.send()
            
            print("🔄 TeamManager: Core Data changes detected, refreshing team data")
        }
    }
    
    // MARK: - Data Caching Methods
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
        
        // Create lightweight struct synchronously - no need for background queue
        let teamData = TeamData(team: team)
        teamDataCache[team.objectID] = teamData
        isLoading = false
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

// MARK: - Environment Support
struct TeamContextKey: @MainActor EnvironmentKey {
    @MainActor static let defaultValue = TeamManager.shared
}

extension EnvironmentValues {
    @MainActor
    var teamContext: TeamManager {
        get { self[TeamContextKey.self] }
        set { self[TeamContextKey.self] = newValue }
    }
}
