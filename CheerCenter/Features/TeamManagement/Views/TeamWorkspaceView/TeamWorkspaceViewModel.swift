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

@MainActor
final class TeamWorkspaceViewModel: BaseViewModelImpl {
    
    // MARK: - Published Properties
    @Published var teamViewModel: TeamViewModel?
    @Published var athleteViewModel: AthleteViewModel?
    @Published var stuntGroupViewModel: StuntGroupViewModel?
    @Published var skillViewModel: SkillViewModel?
    @Published var routineViewModel: RoutineViewModel?
    @Published var practiceTrackerViewModel: PracticeTrackerViewModel?
    
    init(coreDataService: BaseCoreDataService? = nil) {
        super.init(coreDataService: coreDataService)
    }
    
    func loadDataForTeam(team: Team) {
        Task { [weak self] in
            await self?.withLoading(
                operation: {
                    try await self?.coreDataService.fetchForTeamInBackground(entityName: "Team", team: team)
                },
                onSuccess: {
                    self?.teamViewModel = TeamViewModel(team: team, coreDataService: self?.coreDataService)
                    self?.athleteViewModel = AthleteViewModel(team: team, coreDataService: self?.coreDataService)
                    self?.stuntGroupViewModel = StuntGroupViewModel(team: team, coreDataService: self?.coreDataService)
                    self?.skillViewModel = SkillViewModel(team: team, coreDataService: self?.coreDataService)
                    self?.routineViewModel = RoutineViewModel(team: team, coreDataService: self?.coreDataService)
                    self?.practiceTrackerViewModel = PracticeTrackerViewModel(team: team, coreDataService: self?.coreDataService)
                },
                onError: { error in
                    self?.setError("Failed to load team data: \(error.localizedDescription)")
                }
            )
        }
    }
}
