import CoreData
import Foundation
import SwiftUI

/// Unified service to manage team selection, context validation, and data loading
/// Single source of truth for team selection across the entire app
@MainActor
public class TeamManager: ObservableObject {
    static let shared = TeamManager()

    // MARK: - Published Properties
    @Published var selectedTeam: Team?
    @Published var isLoading = false
    @Published var error: Error?

    // MARK: - Computed Properties
    /// Derives team context validity from selectedTeam != nil
    var isTeamContextValid: Bool {
        selectedTeam != nil
    }

    // MARK: - Private Properties
    private var teamDataCache: [NSManagedObjectID: TeamData] = [:]
    private var coreDataObserver: NSObjectProtocol?
    private var refreshTask: Task<Void, Never>?
    private let refreshDebounceInterval: TimeInterval = 0.3  // Debounce rapid changes

    private var hasSetupObserver = false

    private init() {
        // Observer setup is now deferred to first team selection for faster launch
    }

    /// Lazily setup Core Data observer on first use
    private func ensureObserverSetup() {
        guard !hasSetupObserver else { return }
        hasSetupObserver = true
        setupCoreDataObserver()
    }

    deinit {
        refreshTask?.cancel()
        if let observer = coreDataObserver {
            NotificationCenter.default.removeObserver(observer)
            coreDataObserver = nil
        }
    }

    // MARK: - Public API
    /// Set the current team (main public interface)
    func setTeam(_ team: Team?) {
        if let team = team {
            // Validate the team object before setting it
            guard CoreDataSafetyUtils.isValidObject(team) else {
                AppLogger.warning("Attempted to set invalid team object", category: .business)
                selectedTeam = nil
                return
            }
            // Setup observer lazily on first team selection
            ensureObserverSetup()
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

    /// Ensure all data operations are scoped to the current team
    func ensureTeamScopedOperation<T>(_ operation: @escaping (Team) -> T) -> T? {
        guard let team = selectedTeam else {
            AppLogger.warning("TeamManager: No team selected for operation", category: .business)
            return nil
        }
        return operation(team)
    }

    /// Get team-filtered athletes for the current team
    func getTeamAthletes() -> FetchRequest<Athlete> {
        CoreDataRequestBuilder.createAthleteFetchRequest(for: selectedTeam)
    }

    /// Validate that athletes belong to the current team
    func validateAthletesBelongToCurrentTeam(_ athletes: [Athlete]) -> Bool {
        guard let currentTeam = selectedTeam else { return false }
        return CoreDataRequestBuilder.validateAthletesBelongToTeam(
            athletes: athletes, expectedTeam: currentTeam)
    }

    /// Clear team context (useful for testing or logout scenarios)
    func clearTeamContext() {
        clearSelection()
    }

    /// Refresh team context validation (useful when app becomes active)
    func refreshTeamContextValidation() {
        // If team is no longer valid, clear the selection to prevent ghost object usage
        if !isTeamContextValid {
            AppLogger.warning(
                "TeamManager: Selected team is no longer valid, clearing selection",
                category: .business)
            clearSelection()
        }
    }

    // MARK: - Core Data Change Observation

    /// Setup Core Data change observer to refresh UI when data changes
    private func setupCoreDataObserver() {
        // Skip observer setup during tests to prevent conflicts
        guard !TestConfig.kIsRunningTests else {
            AppLogger.test("TeamManager: Skipping Core Data observer setup during tests")
            return
        }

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
        guard let userInfo = notification.userInfo,
              let context = notification.object as? NSManagedObjectContext else {
            return
        }

        // Optimization: Only listen to changes from the viewContext (main thread context).
        // Background contexts will merge their changes into viewContext (handled by PersistenceController),
        // triggering this notification again from the viewContext.
        // This avoids processing the same changes twice and prevents iterating background objects on the main thread.
        if context != PersistenceController.shared.container.viewContext {
            return
        }

        // Safely extract objects from notification, filtering out nil values
        let insertedObjects =
            (userInfo[NSInsertedObjectsKey] as? Set<NSManagedObject>)?.compactMap { $0 } ?? []
        let updatedObjects =
            (userInfo[NSUpdatedObjectsKey] as? Set<NSManagedObject>)?.compactMap { $0 } ?? []
        let deletedObjects =
            (userInfo[NSDeletedObjectsKey] as? Set<NSManagedObject>)?.compactMap { $0 } ?? []

        let allChangedObjects = Set(insertedObjects).union(Set(updatedObjects)).union(
            Set(deletedObjects))

        // Check if any changes affect the current team or its athletes
        let shouldRefresh = allChangedObjects.contains { object in
            isRelevantChange(object: object)
        }

        if shouldRefresh {
            // Cancel any pending refresh task to debounce rapid changes
            refreshTask?.cancel()

            // Schedule a debounced refresh to batch multiple rapid changes
            refreshTask = Task { @MainActor [weak self] in
                // Wait for debounce interval to allow batching of rapid changes
                try? await Task.sleep(
                    nanoseconds: UInt64((self?.refreshDebounceInterval ?? 0.3) * 1_000_000_000))

                // Check if task was cancelled (meaning another change occurred)
                guard !Task.isCancelled else { return }

                guard let self = self else { return }

                // Clear cached data for the current team to force refresh
                if let team = self.selectedTeam {
                    self.teamDataCache.removeValue(forKey: team.objectID)
                }

                // Trigger UI update
                self.objectWillChange.send()

                AppLogger.info(
                    "TeamManager: Core Data changes detected, refreshing team data",
                    category: .coreData)
            }
        }
    }
    
    /// Helper to check if a managed object change is relevant to the current team
    private func isRelevantChange(object: NSManagedObject) -> Bool {
        guard let selectedTeam = selectedTeam else { return false }
        
        // Use thread-safe Object IDs for comparison to prevent concurrency crashes.
        let selectedTeamID = selectedTeam.objectID

        // Direct team changes
        if object.objectID == selectedTeamID {
            return true
        }

        // Athlete changes
        if let athlete = object as? Athlete, let team = athlete.team {
            return team.objectID == selectedTeamID
        }

        // Routine changes
        if let routine = object as? Routine, let team = routine.team {
            return team.objectID == selectedTeamID
        }

        // Practice session changes
        if let session = object as? PracticeSession, let team = session.team {
            return team.objectID == selectedTeamID
        }

        // Skill changes (via routine)
        if let skill = object as? Skill,
           let routine = skill.routine,
           let team = routine.team {
            return team.objectID == selectedTeamID
        }

        // StuntGroup changes
        if let group = object as? StuntGroup, let team = group.team {
            return team.objectID == selectedTeamID
        }

        return false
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
        error = nil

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
struct TeamContextKey: EnvironmentKey {
    static let defaultValue: TeamManager = MainActor.assumeIsolated { TeamManager.shared }
}

extension EnvironmentValues {
    @MainActor
    var teamContext: TeamManager {
        get { self[TeamContextKey.self] }
        set { self[TeamContextKey.self] = newValue }
    }
}
