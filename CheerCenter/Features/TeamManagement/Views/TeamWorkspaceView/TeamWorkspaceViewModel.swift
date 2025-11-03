import CoreData
import Foundation
import SwiftUI

enum TeamTab: String, CaseIterable {
    case overview = "Overview"
    case athletes = "Athletes"
    case routine = "Routine"
    case practice = "Practice"
    case stunts = "Stunts"
}

enum ActiveSheet: Identifiable {
    case addAthlete
    case addStuntGroup
    case addStuntSkill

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
    let team: Team // The specific team for this workspace instance.
    
    // Child ViewModels are now injected, not created internally.
    internal let athleteViewModel: AthleteViewModel
    internal let stuntGroupViewModel: StuntGroupViewModel
    internal let skillViewModel: SkillViewModel
    internal let routineViewModel: RoutineViewModel
    internal let practiceTrackerViewModel: PracticeTrackerViewModel
    internal let stuntsTabViewModel: StuntsTabViewModel
    
    // MARK: - Initialization
    
    init(
        team: Team,
        coreDataService: BaseCoreDataService,
        athleteViewModel: AthleteViewModel,
        stuntGroupViewModel: StuntGroupViewModel,
        skillViewModel: SkillViewModel,
        routineViewModel: RoutineViewModel,
        practiceTrackerViewModel: PracticeTrackerViewModel,
        stuntsTabViewModel: StuntsTabViewModel
    ) {
        self.team = team
        self.athleteViewModel = athleteViewModel
        self.stuntGroupViewModel = stuntGroupViewModel
        self.skillViewModel = skillViewModel
        self.routineViewModel = routineViewModel
        self.practiceTrackerViewModel = practiceTrackerViewModel
        self.stuntsTabViewModel = stuntsTabViewModel
    }
    
    // MARK: - Public Methods
    
    func handleSwitchTeam(dismiss: DismissAction) {
        // Note: This method is deprecated - TeamWorkspaceView now handles team switching directly
        // Keeping for backward compatibility with other call sites
        dismiss()
    }
    
    func onViewAppear() {
        Task { [weak self] in
            guard let self = self else { return }
            // Any initial data loading can happen here.
            // For example, setting the team on view models that need it
            self.athleteViewModel.setTeam(team)
            self.stuntGroupViewModel.setTeam(team)
            self.stuntsTabViewModel.fetchData()
            // SkillViewModel manages skills independently and doesn't need setTeam
        }
    }
}