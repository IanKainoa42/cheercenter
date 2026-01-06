//
//  AppStateManager.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import Combine
import CoreData
import SwiftUI

// MARK: SPLIT CANDIDATE: Singleton & Dependency Handling
// MARK: SPLIT CANDIDATE: ViewModel Ownership/Composition
// MARK: SPLIT CANDIDATE: Navigation & App State
// MARK: SPLIT CANDIDATE: Error Management & Subscriptions

@MainActor
class AppStateManager: ObservableObject {
    // MARK: - Core Services
    @Published var teamManager = TeamManager.shared
    @Published var globalUIState = GlobalUIState()

    // MARK: - ViewModels (Lazy Initialized)
    // ViewModels are initialized on first access to reduce startup time
    @Published private(set) var athleteViewModel: AthleteViewModel?
    @Published private(set) var skillViewModel: SkillViewModel?
    @Published private(set) var routineViewModel: RoutineViewModel?
    @Published private(set) var stuntGroupViewModel: StuntGroupViewModel?
    @Published private(set) var practiceSessionViewModel: PracticeSessionViewModel?

    // MARK: - UI State
    //isLoading, errorMessage, and showingError are now managed by GlobalUIState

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
            AppLogger.info(
                "AppStateManager: Skipping ViewModel initialization (test mode)",
                category: .lifecycle)
            return
        }
    }

    deinit {
        cancellables.removeAll()
    }

    /// Configure with Core Data context, but defer ViewModel creation until needed.
    /// - Parameter persistenceController: Initialized persistence controller to pull contexts from.
    func configure(using persistenceController: PersistenceController) {
        guard !dependenciesConfigured else { return }
        guard !TestConfig.kIsRunningTests else { return }

        // ViewModels will be lazy-loaded via DependencyContainer
        AppLogger.performance(
            "AppStateManager configured (ViewModels will be lazy-loaded via DependencyContainer)",
            level: .info)

        setupBindings()
        dependenciesConfigured = true
    }

    // MARK: - Lazy ViewModel Accessors
    // ViewModels are now resolved directly via DependencyContainer.
    // These accessors are kept for backward compatibility if any other views still use AppStateManager to access them,
    // but they now simply forward to DependencyContainer.

    /// Get or create the AthleteViewModel
    func getAthleteViewModel() -> AthleteViewModel? {
        return DependencyContainer.shared.athleteViewModel
    }

    /// Get or create the SkillViewModel
    func getSkillViewModel() -> SkillViewModel? {
        return DependencyContainer.shared.skillViewModel
    }

    /// Get or create the RoutineViewModel
    func getRoutineViewModel() -> RoutineViewModel? {
        return DependencyContainer.shared.routineViewModel
    }

    /// Get or create the StuntGroupViewModel
    func getStuntGroupViewModel() -> StuntGroupViewModel? {
        return DependencyContainer.shared.stuntGroupViewModel
    }

    /// Get or create the PracticeSessionViewModel
    func getPracticeSessionViewModel() -> PracticeSessionViewModel? {
        return DependencyContainer.shared.practiceSessionViewModel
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
        // We need to handle the optionals safely. If a VM is nil, it's not loading.

        let teamLoading: AnyPublisher<Bool, Never> = teamManager.$isLoading.eraseToAnyPublisher()

        let athleteLoading: AnyPublisher<Bool, Never> =
            $athleteViewModel
            .flatMap { (vm: AthleteViewModel?) -> AnyPublisher<Bool, Never> in
                vm?.viewState.$isLoading.eraseToAnyPublisher() ?? Just(false).eraseToAnyPublisher()
            }
            .eraseToAnyPublisher()

        let skillLoading: AnyPublisher<Bool, Never> =
            $skillViewModel
            .flatMap { (vm: SkillViewModel?) -> AnyPublisher<Bool, Never> in
                vm?.viewState.$isLoading.eraseToAnyPublisher() ?? Just(false).eraseToAnyPublisher()
            }
            .eraseToAnyPublisher()

        let routineLoading: AnyPublisher<Bool, Never> =
            $routineViewModel
            .flatMap { (vm: RoutineViewModel?) -> AnyPublisher<Bool, Never> in
                vm?.viewState.$isLoading.eraseToAnyPublisher() ?? Just(false).eraseToAnyPublisher()
            }
            .eraseToAnyPublisher()

        Publishers.CombineLatest4(
            teamLoading,
            athleteLoading,
            skillLoading,
            routineLoading
        )
        .map { teamLoading, athleteLoading, skillLoading, routineLoading in
            teamLoading || athleteLoading || skillLoading || routineLoading
        }
        .assign(to: &globalUIState.$isLoading)

        // Bind error states - merge from multiple ViewModels
        let teamError: AnyPublisher<Error?, Never> = teamManager.$error.eraseToAnyPublisher()

        let athleteError: AnyPublisher<Error?, Never> =
            $athleteViewModel
            .flatMap { (vm: AthleteViewModel?) -> AnyPublisher<Error?, Never> in
                vm?.viewState.$error.eraseToAnyPublisher() ?? Just(nil).eraseToAnyPublisher()
            }
            .eraseToAnyPublisher()

        let skillError: AnyPublisher<Error?, Never> =
            $skillViewModel
            .flatMap { (vm: SkillViewModel?) -> AnyPublisher<Error?, Never> in
                vm?.viewState.$error.eraseToAnyPublisher() ?? Just(nil).eraseToAnyPublisher()
            }
            .eraseToAnyPublisher()

        let routineError: AnyPublisher<Error?, Never> =
            $routineViewModel
            .flatMap { (vm: RoutineViewModel?) -> AnyPublisher<Error?, Never> in
                vm?.viewState.$error.eraseToAnyPublisher() ?? Just(nil).eraseToAnyPublisher()
            }
            .eraseToAnyPublisher()

        Publishers.Merge4(
            teamError,
            athleteError,
            skillError,
            routineError
        )
        .compactMap { $0 }
        .sink { [weak self] error in
            self?.globalUIState.error = error
            self?.globalUIState.showingError = true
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
}

// MARK: - View Extension (Removed)
// The withAppState() extension has been removed as part of the singleton pattern elimination
