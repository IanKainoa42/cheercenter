//
//  AppStateManager.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import Combine
import CoreData
import Foundation
import SwiftUI

// MARK: SPLIT CANDIDATE: Singleton & Dependency Handling
// MARK: SPLIT CANDIDATE: ViewModel Ownership/Composition
// MARK: SPLIT CANDIDATE: Navigation & App State
// MARK: SPLIT CANDIDATE: Error Management & Subscriptions

@MainActor
class AppStateManager: ObservableObject {
    // MARK: - Singleton (Removed)
    // The singleton pattern has been removed to improve testability and modularity
    
    // MARK: - Core Services
    @Published var teamManager = TeamManager.shared
    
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
    /// Delegates to TeamManager for single source of truth
    var selectedTeam: Team? {
        get { teamManager.selectedTeam }
        set { teamManager.setTeam(newValue) }
    }
    
    private var cancellables = Set<AnyCancellable>()
    private var dependenciesConfigured = false
    
    init() {
        // Skip ViewModel initialization during tests to prevent Core Data conflicts
        guard !TestConfig.kIsRunningTests else {
            print("🧪 AppStateManager: Skipping ViewModel initialization (test mode)")
            return
        }
    }
    
    deinit {
        cancellables.removeAll()
    }
    
    /// Lazily configure heavy dependencies once Core Data is ready.
    /// - Parameter persistenceController: Initialized persistence controller to pull contexts from.
    func configure(using persistenceController: PersistenceController) {
        guard !dependenciesConfigured else { return }
        guard !TestConfig.kIsRunningTests else { return }
        
        let viewContext = persistenceController.container.viewContext
        let makeService: () -> BaseCoreDataService = {
            BaseCoreDataService(context: viewContext)
        }
        
        athleteViewModel = AthleteViewModel(coreDataService: makeService())
        skillViewModel = SkillViewModel(coreDataService: makeService())
        
        let routineCoreDataService = makeService()
        let routineCRUD = RoutineCRUDService(context: routineCoreDataService.context)
        routineViewModel = RoutineViewModel(
            coreDataService: routineCoreDataService,
            categoryService: CategoryService.shared,
            routineCRUDService: routineCRUD
        )
        
        stuntGroupViewModel = StuntGroupViewModel(coreDataService: makeService())
        practiceSessionViewModel = PracticeSessionViewModel(coreDataService: makeService())
        
        setupBindings()
        dependenciesConfigured = true
    }
    
    // MARK: - Setup
    
    private func setupBindings() {
        // Observe teamManager changes to trigger UI updates when selectedTeam changes
        teamManager.objectWillChange
            .sink { [weak self] (_: Any) in
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)
        
        // Bind loading states - aggregate from multiple ViewModels
        Publishers.CombineLatest4(
            teamManager.$isLoading,
            athleteViewModel.viewState.$isLoading,
            skillViewModel.viewState.$isLoading,
            routineViewModel.viewState.$isLoading
        )
        .map { teamLoading, athleteLoading, skillLoading, routineLoading in
            teamLoading || athleteLoading || skillLoading || routineLoading
        }
        .assign(to: &$isLoading)
        
        // Bind error states - merge from multiple ViewModels
        Publishers.Merge4(
            teamManager.$errorMessage,
            athleteViewModel.viewState.$errorMessage,
            skillViewModel.viewState.$errorMessage,
            routineViewModel.viewState.$errorMessage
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
    }
    
    func clearSelection() {
        teamManager.clearSelection()
    }
    
    func dismissError() {
        errorMessage = nil
        showingError = false
    }
}

// MARK: - View Extension (Removed)
// The withAppState() extension has been removed as part of the singleton pattern elimination

