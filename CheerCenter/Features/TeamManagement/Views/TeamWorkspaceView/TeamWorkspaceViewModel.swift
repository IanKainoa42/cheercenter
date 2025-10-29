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
    
    // These are regular vars, not lazy, to ensure proper initialization order
    let athleteViewModel: AthleteViewModel
    let stuntGroupViewModel: StuntGroupViewModel
    let skillViewModel: SkillViewModel
    let routineViewModel: RoutineViewModel
    let practiceTrackerViewModel: PracticeTrackerViewModel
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
        
        // Initialize view models in proper order before super.init
        self.athleteViewModel = AthleteViewModel(coreDataService: coreDataService)
        self.stuntGroupViewModel = StuntGroupViewModel(coreDataService: coreDataService)
        self.skillViewModel = SkillViewModel(coreDataService: coreDataService)
        self.routineViewModel = RoutineViewModel(coreDataService: coreDataService)
        
        // Initialize practice tracker last as it needs the team
        let vm = PracticeTrackerViewModel(coreDataService: coreDataService)
        vm.setTeam(team)
        self.practiceTrackerViewModel = vm
        
        super.init(coreDataService: coreDataService)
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

