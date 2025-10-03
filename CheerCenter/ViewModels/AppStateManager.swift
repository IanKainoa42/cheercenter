import SwiftUI
import CoreData
import Combine

// MARK: - App State Manager

@MainActor
class AppStateManager: ObservableObject {
    // MARK: - Singleton
    static let shared = AppStateManager()
    
    // MARK: - Core Services
    @Published var teamManager = TeamManager.shared
    @Published var performanceOptimizer = PerformanceOptimizer.shared
    
    // MARK: - ViewModels
    @Published var athleteViewModel = AthleteViewModel()
    @Published var skillViewModel = SkillViewModel()
    @Published var routineViewModel = RoutineViewModel()
    @Published var stuntGroupViewModel = StuntGroupViewModel()
    @Published var practiceSessionViewModel = PracticeSessionViewModel()
    
    // MARK: - UI State
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showingError = false
    
    // MARK: - Navigation State
    @Published var selectedTeam: Team?
    @Published var currentView: AppView = .teamSelection
    
    private var cancellables = Set<AnyCancellable>()
    
    private init() {
        setupBindings()
    }
    
    // MARK: - Setup
    
    private func setupBindings() {
        // Bind team selection
        teamManager.$selectedTeam
            .assign(to: &$selectedTeam)
        
        // Bind loading states
        Publishers.CombineLatest4(
            teamManager.$isLoading,
            athleteViewModel.$isLoading,
            skillViewModel.$isLoading,
            routineViewModel.$isLoading
        )
        .map { teamLoading, athleteLoading, skillLoading, routineLoading in
            teamLoading || athleteLoading || skillLoading || routineLoading
        }
        .assign(to: &$isLoading)
        
        // Bind error states
        Publishers.Merge4(
            teamManager.$errorMessage,
            athleteViewModel.$errorMessage,
            skillViewModel.$errorMessage,
            routineViewModel.$errorMessage
        )
        .compactMap { $0 }
        .sink { [weak self] errorMessage in
            self?.errorMessage = errorMessage
            self?.showingError = true
        }
        .store(in: &cancellables)
    }
    
    // MARK: - Actions
    
    func switchTeam(_ team: Team) {
        teamManager.selectTeam(team)
        currentView = .teamWorkspace
    }
    
    func clearSelection() {
        teamManager.clearSelection()
        currentView = .teamSelection
    }
    
    func dismissError() {
        errorMessage = nil
        showingError = false
    }
    
    func refreshAll() {
        Task {
            await teamManager.refreshTeams()
            await athleteViewModel.refreshData()
            await skillViewModel.refreshData()
            await routineViewModel.refreshData()
        }
    }
}

// MARK: - App View Enum

enum AppView: String, CaseIterable {
    case teamSelection = "team_selection"
    case teamWorkspace = "team_workspace"
    case athleteAnalytics = "athlete_analytics"
    case practiceTracker = "practice_tracker"
    case routineScoring = "routine_scoring"
}

// MARK: - Environment Key

struct AppStateManagerKey: EnvironmentKey {
    static let defaultValue = AppStateManager.shared
}

extension EnvironmentValues {
    var appState: AppStateManager {
        get { self[AppStateManagerKey.self] }
        set { self[AppStateManagerKey.self] = newValue }
    }
}

// MARK: - View Extension

extension View {
    func withAppState() -> some View {
        self.environmentObject(AppStateManager.shared)
    }
}
