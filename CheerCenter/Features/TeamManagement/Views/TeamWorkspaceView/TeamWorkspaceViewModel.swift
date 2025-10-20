import CoreData
import Foundation
import SwiftUI

@MainActor
final class TeamWorkspaceViewModel: ObservableObject {
    @Published var selectedTab: TeamTab = .overview
    @Published var loadedTabs: Set<TeamTab> = [.overview]
    @Published var isInitialLoad = true
    
    private let athleteViewModel: AthleteViewModel
    private let stuntGroupViewModel: StuntGroupViewModel
    private let onSwitchTeam: () -> Void
    
    lazy var teamDataService = UnifiedTeamService()  // Lazy to avoid triggering PersistenceController during tests

    init(
        athleteViewModel: AthleteViewModel,
        stuntGroupViewModel: StuntGroupViewModel,
        onSwitchTeam: @escaping () -> Void
    ) {
        self.athleteViewModel = athleteViewModel
        self.stuntGroupViewModel = stuntGroupViewModel
        self.onSwitchTeam = onSwitchTeam
    }
    
    var isLoading: Bool {
        false // UnifiedTeamService is synchronous, no loading state
    }
    
    var loadingMessage: String? {
        if isLoading {
            return "Syncing team data…"
        }
        return nil
    }
    
    func handleSwitchTeam(dismiss: DismissAction) {
        onSwitchTeam()
        dismiss()
    }
    
    func loadDataForTeam(_ team: Team) async {
        // Since we're using direct loading, this is now synchronous
        teamDataService.loadDataForTeam(team)
    }
    
    func refreshIfStale() async -> Bool {
        // Underlying service call is synchronous; don't use await
        teamDataService.refreshIfStale()
    }
    
    func onTabSelected(_ tab: TeamTab) {
        selectedTab = tab
        loadedTabs.insert(tab)
    }
    
    func onViewAppear(team: Team) {
        selectedTab = .overview
        loadedTabs = [.overview]
        
        // Always ensure shared view models are scoped to the current team
        athleteViewModel.setTeam(team)
        stuntGroupViewModel.setTeam(team)
        
        // Initialize data immediately
        if isInitialLoad {
            isInitialLoad = false
            Task { [weak self] in
                // Use the async wrapper to keep call sites consistent
                await self?.loadDataForTeam(team)
            }
        } else {
            // Refresh cache if stale when returning to view
            Task { [weak self] in
                _ = await self?.refreshIfStale()
            }
        }
        
        // Safety mechanism: Clear loading state after 2 seconds if still loading (reduced since we use direct loading)
        Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000) // 2 seconds
            if isLoading {
                print("⚠️ Team data loading exceeded 2 seconds, forcing clear")
                teamDataService.forceClearLoading()
            }
        }
    }
}

// MARK: - Team Tab Enum

enum TeamTab: Hashable {
    case overview
    case athletes
    case stunts
    case routine
    case practice
}
