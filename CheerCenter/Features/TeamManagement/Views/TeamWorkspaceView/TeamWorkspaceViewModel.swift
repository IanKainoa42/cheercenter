import CoreData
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
    case yodeckSettings

    var id: Self { self }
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
    // Child ViewModels are now injected, not created internally.
    internal var athleteViewModel: AthleteViewModel
    internal var stuntGroupViewModel: StuntGroupViewModel
    internal var skillViewModel: SkillViewModel
    internal var routineViewModel: RoutineViewModel
    internal var practiceTrackerViewModel: PracticeTrackerViewModel
    internal var stuntsTabViewModel: StuntsTabViewModel
    internal var competitionViewModel: CompetitionViewModel

    // MARK: - Initialization

    init(
        team: Team,
        athleteViewModel: AthleteViewModel,
        stuntGroupViewModel: StuntGroupViewModel,
        skillViewModel: SkillViewModel,
        routineViewModel: RoutineViewModel,
        practiceTrackerViewModel: PracticeTrackerViewModel,
        stuntsTabViewModel: StuntsTabViewModel,
        competitionViewModel: CompetitionViewModel
    ) {
        self.team = team
        self.athleteViewModel = athleteViewModel
        self.stuntGroupViewModel = stuntGroupViewModel
        self.skillViewModel = skillViewModel
        self.routineViewModel = routineViewModel
        self.practiceTrackerViewModel = practiceTrackerViewModel
        self.stuntsTabViewModel = stuntsTabViewModel
        self.competitionViewModel = competitionViewModel
    }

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
            // SkillViewModel manages skills independently and doesn't need setTeam
        }
    }
}
