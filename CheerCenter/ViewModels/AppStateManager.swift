//
//  AppStateManager.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import Combine
import CoreData
import SwiftUI

// MARK: - App State Manager

@MainActor
class AppStateManager: ObservableObject {
    // MARK: - Singleton
    static let shared = AppStateManager()
    
    // MARK: - Core Services
    @Published var teamManager = TeamManager.shared
    @Published var backgroundTaskRunner = BackgroundTaskRunner.shared
    
    // MARK: - ViewModels
    @Published private(set) var athleteViewModel: AthleteViewModel!
    @Published private(set) var skillViewModel: SkillViewModel!
    @Published private(set) var routineViewModel: RoutineViewModel!
    @Published private(set) var stuntGroupViewModel: StuntGroupViewModel!
    @Published private(set) var practiceSessionViewModel: PracticeSessionViewModel!
    
    // MARK: - UI State
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showingError = false
    
    // MARK: - Navigation State
    @Published var selectedTeam: Team?
    @Published var currentView: AppView = .teamSelection
    
    private var cancellables = Set<AnyCancellable>()
    
    private init() {
        // Initialize ViewModels
        athleteViewModel = AthleteViewModel()
        skillViewModel = SkillViewModel()
        routineViewModel = RoutineViewModel()
        stuntGroupViewModel = StuntGroupViewModel()
        practiceSessionViewModel = PracticeSessionViewModel()
        
        setupBindings()
    }
    
    deinit {
        cancellables.removeAll()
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
        teamManager.setTeam(team)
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
            // Refresh team context validation
            teamManager.refreshTeamContextValidation()
            // Refresh stunt group data if available
            await stuntGroupViewModel.refreshData()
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
    nonisolated static let defaultValue = AppStateManager.shared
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
