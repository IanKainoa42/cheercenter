import Foundation
import CoreData
import SwiftUI

@MainActor
class TeamWorkspaceViewModel: ObservableObject {
    @Published var selectedTab: TeamTab = .overview
    @Published var loadedTabs: Set<TeamTab> = [.overview]
    @Published var isInitialLoad = true
    
    let teamDataService = TeamDataService()
    
    var isLoading: Bool {
        teamDataService.isLoading
    }
    
    var loadingMessage: String? {
        if teamDataService.isLoading {
            return "Syncing team data…"
        }
        return nil
    }
    
    func handleSwitchTeam(appState: AppStateManager, dismiss: DismissAction) {
        appState.clearSelection()
        dismiss()
    }
    
    func loadDataForTeam(_ team: Team) async {
        await teamDataService.loadDataForTeam(team)
    }
    
    func refreshIfStale() async -> Bool {
        return await teamDataService.refreshIfStale()
    }
    
    func onTabSelected(_ tab: TeamTab) {
        selectedTab = tab
        loadedTabs.insert(tab)
    }
    
    func onViewAppear(team: Team, appState: AppStateManager) {
        selectedTab = .overview
        loadedTabs = [.overview]
        
        // Initialize data immediately
        if isInitialLoad {
            isInitialLoad = false
            appState.athleteViewModel.setTeam(team)
            Task {
                await teamDataService.loadDataForTeam(team)
            }
        } else {
            // Refresh cache if stale when returning to view
            Task {
                _ = await teamDataService.refreshIfStale()
            }
        }
    }
}

// MARK: - Team Tab Enum

enum TeamTab: Hashable {
    case overview
    case athletes
    case routine
    case practice
}
