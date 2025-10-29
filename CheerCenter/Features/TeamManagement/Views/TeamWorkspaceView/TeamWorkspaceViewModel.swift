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
final class TeamWorkspaceViewModel: BaseViewModelImpl {
    
    // MARK: - Published Properties
    @Published var selectedTab: TeamTab = .overview
    @Published var loadingMessage: String?
    @Published var activeSheet: ActiveSheet?
    
    // MARK: - ViewModels
    let team: Team
    lazy var athleteViewModel: AthleteViewModel = {
        AthleteViewModel(coreDataService: coreDataService)
    }()
    lazy var stuntGroupViewModel: StuntGroupViewModel = {
        StuntGroupViewModel(coreDataService: coreDataService)
    }()
    lazy var skillViewModel: SkillViewModel = {
        SkillViewModel(coreDataService: coreDataService)
    }()
    lazy var routineViewModel: RoutineViewModel = {
        RoutineViewModel(coreDataService: coreDataService)
    }()
    lazy var practiceTrackerViewModel: PracticeTrackerViewModel = {
        let vm = PracticeTrackerViewModel(coreDataService: coreDataService)
        vm.setTeam(team)
        return vm
    }()
    lazy var stuntsTabViewModel: StuntsTabViewModel = {
        StuntsTabViewModel(
            team: team,
            routine: team.routine,
            viewContext: coreDataService.context,
            skillViewModel: skillViewModel,
            stuntGroupViewModel: stuntGroupViewModel
        )
    }()
    
    // MARK: - Initialization
    
    init(team: Team, coreDataService: BaseCoreDataService? = nil) {
        self.team = team
        super.init(coreDataService: coreDataService)
        // Initialize lazy views immediately to avoid issues in TabView
        _ = athleteViewModel
        _ = stuntGroupViewModel
        _ = skillViewModel
        _ = routineViewModel
        _ = practiceTrackerViewModel
    }
    
    // MARK: - Public Methods
    
    func handleSwitchTeam(dismiss: DismissAction) {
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

