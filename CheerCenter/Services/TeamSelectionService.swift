import Foundation
import CoreData
import SwiftUI

/// Unified service to manage team selection, context validation, and data loading
/// Replaces both TeamSelectionService and TeamContextManager to eliminate duplicate state
@MainActor
class TeamSelectionService: ObservableObject {
    static let shared = TeamSelectionService()
    
    // MARK: - Published Properties
    @Published var selectedTeam: Team?
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published private(set) var isTeamContextValid = true
    
    // MARK: - Private Properties
    private var teamDataCache: [NSManagedObjectID: TeamData] = [:]
    private var coreDataObserver: NSObjectProtocol?
    
    private init() {
        setupCoreDataObserver()
    }
    
    deinit {
        if let observer = coreDataObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }
    
    // MARK: - Team Selection Methods
    /// Select a team and load only its data
    func selectTeam(_ team: Team) {
        selectedTeam = team
        validateTeamContext()
        loadTeamDataIfNeeded(team)
    }
    
    /// Clear current team selection
    func clearSelection() {
        selectedTeam = nil
        isTeamContextValid = false
        // Keep cache for quick switching
    }
    
    // MARK: - Backward Compatibility API (TeamContextManager methods)
    /// Set the current team context (backward compatibility)
    func setCurrentTeam(_ team: Team?) {
        if let team = team {
            selectTeam(team)
        } else {
            clearSelection()
        }
    }
    
    /// Get the current team context (backward compatibility)
    var team: Team? {
        return selectedTeam
    }
    
    /// Get the current team (alias for selectedTeam)
    var currentTeam: Team? {
        return selectedTeam
    }
    
    /// Validate that the current team context is valid
    private func validateTeamContext() {
        guard let team = selectedTeam,
              let context = team.managedObjectContext else {
            isTeamContextValid = false
            return
        }
        
        // Check if team still exists in persistent store and hasn't been deleted
        let isTeamValid = context.object(with: team.objectID).isFault == false && 
                         !context.deletedObjects.contains(team)
        
        isTeamContextValid = isTeamValid
    }
    
    /// Ensure all data operations are scoped to the current team
    func ensureTeamScopedOperation<T>(_ operation: @escaping (Team) -> T) -> T? {
        guard let team = selectedTeam else {
            print("⚠️ TeamSelectionService: No team selected for operation")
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
        validateTeamContext()
        
        // If team is no longer valid, clear the selection to prevent ghost object usage
        if !isTeamContextValid {
            print("⚠️ TeamSelectionService: Selected team is no longer valid, clearing selection")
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
            // Direct team changes
            if let team = object as? Team, team == selectedTeam {
                return true
            }
            
            // Athlete changes that belong to current team
            if let athlete = object as? Athlete,
               let athleteTeam = athlete.team,
               athleteTeam == selectedTeam {
                return true
            }
            
            // Routine changes that belong to current team
            if let routine = object as? Routine,
               let routineTeam = routine.team,
               routineTeam == selectedTeam {
                return true
            }
            
            // Practice session changes that belong to current team
            if let practiceSession = object as? PracticeSession,
               let practiceTeam = practiceSession.team,
               practiceTeam == selectedTeam {
                return true
            }
            
            return false
        }
        
        if shouldRefresh {
            // Refresh team context validation
            validateTeamContext()
            
            // Clear cached data for the current team to force refresh
            if let team = selectedTeam {
                teamDataCache.removeValue(forKey: team.objectID)
            }
            
            // Trigger UI update
            objectWillChange.send()
            
            print("🔄 TeamSelectionService: Core Data changes detected, refreshing team data")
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

// MARK: - Environment Support (Backward Compatibility)
struct TeamContextKey: @MainActor EnvironmentKey {
    @MainActor static let defaultValue = TeamSelectionService.shared
}

extension EnvironmentValues {
    @MainActor
    var teamContext: TeamSelectionService {
        get { self[TeamContextKey.self] }
        set { self[TeamContextKey.self] = newValue }
    }
}
