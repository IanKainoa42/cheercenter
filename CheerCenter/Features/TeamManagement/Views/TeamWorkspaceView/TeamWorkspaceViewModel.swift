import Combine
import CoreData
import Foundation
import SwiftUI

enum TeamTab: String, CaseIterable {
    case overview = "Overview"
    case athletes = "Athletes"
    case routine = "Routine"
    case practice = "Practice"
    case stunts = "Stunts"
    case competition = "Competition"
}

enum ActiveSheet: Identifiable {
    case addAthlete
    case addStuntGroup
    case addStuntSkill

    var id: Self { self }
}

struct TeamWorkspaceDependencies {
    let athleteViewModel: AthleteViewModel
    let stuntGroupViewModel: StuntGroupViewModel
    let skillViewModel: SkillViewModel
    let routineViewModel: RoutineViewModel
    let practiceTrackerViewModel: PracticeTrackerViewModel
    let stuntsTabViewModel: StuntsTabViewModel
    let competitionViewModel: CompetitionViewModel
}

@MainActor
final class TeamWorkspaceViewModel: ObservableObject, BaseViewModel {
    @Published var viewState = ViewState()

    // MARK: - Published Properties
    @Published var selectedTab: TeamTab = .overview
    @Published var loadingMessage: String?
    @Published var activeSheet: ActiveSheet?

    // MARK: - ViewModels

    // MARK: - Dependencies
    let team: Team  // The specific team for this workspace instance.

    // Child ViewModels are now injected, not created internally.
    let athleteViewModel: AthleteViewModel
    let stuntGroupViewModel: StuntGroupViewModel
    let skillViewModel: SkillViewModel
    let routineViewModel: RoutineViewModel
    let practiceTrackerViewModel: PracticeTrackerViewModel
    let stuntsTabViewModel: StuntsTabViewModel
    let competitionViewModel: CompetitionViewModel

    // Scoring
    @Published var scoringEngine = RoutineScoringEngine()
    @Published var isRoutineFullySetup = false

    // MARK: - Initialization

    init(
        team: Team,
        dependencies: TeamWorkspaceDependencies
    ) {
        self.team = team
        self.athleteViewModel = dependencies.athleteViewModel
        self.stuntGroupViewModel = dependencies.stuntGroupViewModel
        self.skillViewModel = dependencies.skillViewModel
        self.routineViewModel = dependencies.routineViewModel
        self.practiceTrackerViewModel = dependencies.practiceTrackerViewModel
        self.stuntsTabViewModel = dependencies.stuntsTabViewModel
        self.competitionViewModel = dependencies.competitionViewModel

        setupNotifications()
    }

    // MARK: - Private Properties
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Public Methods

    func onViewAppear() {
        Task { [weak self] in
            guard let self = self else { return }
            // Any initial data loading can happen here.
            // For example, setting the team on view models that need it
            self.athleteViewModel.setTeam(team)
            self.stuntGroupViewModel.setTeam(team)
            self.practiceTrackerViewModel.setTeam(team)
            self.competitionViewModel.setTeam(team)
            self.stuntsTabViewModel.fetchData()

            // Initial score if engine is ready
            if self.scoringEngine.isInitialized {
                self.scoringEngine.scoreRoutine(for: team)
            }
        }
    }

    private func setupNotifications() {
        NotificationCenter.default.publisher(for: Notification.Name.skillAssignmentChanged)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                if let self = self {
                    self.scoringEngine.scoreRoutine(for: self.team)
                }
            }
            .store(in: &cancellables)

        // Observe scoring engine initialization
        scoringEngine.$isInitialized
            .receive(on: RunLoop.main)
            .filter { $0 }  // Only when true
            .sink { [weak self] (_: Bool) in
                guard let self = self else { return }
                self.scoringEngine.scoreRoutine(for: self.team)
            }
            .store(in: &cancellables)
    }
}
