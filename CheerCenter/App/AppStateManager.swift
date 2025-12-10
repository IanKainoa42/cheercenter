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
    // MARK: - Singleton (Removed)
    // The singleton pattern has been removed to improve testability and modularity

    // MARK: - Core Services
    @Published var teamManager = TeamManager.shared
    @Published var yodeckManager = YodeckManager()

    // MARK: - ViewModels (Lazy Initialized)
    // ViewModels are initialized on first access to reduce startup time
    @Published private(set) var athleteViewModel: AthleteViewModel?
    @Published private(set) var skillViewModel: SkillViewModel?
    @Published private(set) var routineViewModel: RoutineViewModel?
    @Published private(set) var stuntGroupViewModel: StuntGroupViewModel?
    @Published private(set) var practiceSessionViewModel: PracticeSessionViewModel?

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
    private var viewContext: NSManagedObjectContext?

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

        // Store context for lazy ViewModel initialization
        self.viewContext = persistenceController.container.viewContext
        AppLogger.performance(
            "AppStateManager configured with Core Data context (ViewModels will be lazy-loaded)",
            level: .info)

        setupBindings()
        dependenciesConfigured = true
    }

    // MARK: - Lazy ViewModel Accessors

    /// Get or create the AthleteViewModel
    func getAthleteViewModel() -> AthleteViewModel? {
        if athleteViewModel == nil, let context = viewContext {
            athleteViewModel = AthleteViewModel(
                coreDataService: BaseCoreDataService(context: context))
            AppLogger.performance("Lazy-initialized AthleteViewModel", level: .debug)
        }
        return athleteViewModel
    }

    /// Get or create the SkillViewModel
    func getSkillViewModel() -> SkillViewModel? {
        if skillViewModel == nil, let context = viewContext {
            skillViewModel = SkillViewModel(coreDataService: BaseCoreDataService(context: context))
            AppLogger.performance("Lazy-initialized SkillViewModel", level: .debug)
        }
        return skillViewModel
    }

    /// Get or create the RoutineViewModel
    func getRoutineViewModel() -> RoutineViewModel? {
        if routineViewModel == nil, let context = viewContext {
            routineViewModel = RoutineViewModel(
                categoryService: CategoryService.shared,
                routineCRUDService: RoutineCRUDService(context: context)
            )
            AppLogger.performance("Lazy-initialized RoutineViewModel", level: .debug)
        }
        return routineViewModel
    }

    /// Get or create the StuntGroupViewModel
    func getStuntGroupViewModel() -> StuntGroupViewModel? {
        if stuntGroupViewModel == nil, let context = viewContext {
            stuntGroupViewModel = StuntGroupViewModel(
                coreDataService: BaseCoreDataService(context: context))
            AppLogger.performance("Lazy-initialized StuntGroupViewModel", level: .debug)
        }
        return stuntGroupViewModel
    }

    /// Get or create the PracticeSessionViewModel
    func getPracticeSessionViewModel() -> PracticeSessionViewModel? {
        if practiceSessionViewModel == nil, let context = viewContext {
            practiceSessionViewModel = PracticeSessionViewModel(
                coreDataService: BaseCoreDataService(context: context))
            AppLogger.performance("Lazy-initialized PracticeSessionViewModel", level: .debug)
        }
        return practiceSessionViewModel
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
        .assign(to: &$isLoading)

        // Bind error states - merge from multiple ViewModels

        let teamError: AnyPublisher<String?, Never> = teamManager.$errorMessage
            .eraseToAnyPublisher()

        let athleteError: AnyPublisher<String?, Never> =
            $athleteViewModel
            .flatMap { (vm: AthleteViewModel?) -> AnyPublisher<String?, Never> in
                vm?.viewState.$errorMessage.eraseToAnyPublisher() ?? Just(nil).eraseToAnyPublisher()
            }
            .eraseToAnyPublisher()

        let skillError: AnyPublisher<String?, Never> =
            $skillViewModel
            .flatMap { (vm: SkillViewModel?) -> AnyPublisher<String?, Never> in
                vm?.viewState.$errorMessage.eraseToAnyPublisher() ?? Just(nil).eraseToAnyPublisher()
            }
            .eraseToAnyPublisher()

        let routineError: AnyPublisher<String?, Never> =
            $routineViewModel
            .flatMap { (vm: RoutineViewModel?) -> AnyPublisher<String?, Never> in
                vm?.viewState.$errorMessage.eraseToAnyPublisher() ?? Just(nil).eraseToAnyPublisher()
            }
            .eraseToAnyPublisher()

        Publishers.Merge4(
            teamError,
            athleteError,
            skillError,
            routineError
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
