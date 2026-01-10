//
//  DependencyContainer.swift
//  CheerCenter
//
//  Created during refactoring on 10/18/25.
//

import CoreData
import Foundation

/// Centralized dependency injection container for CheerCenter
/// Provides a clean way to manage dependencies and enable proper testing
@MainActor
final class DependencyContainer: ObservableObject {

    // MARK: - Singleton

    static let shared = DependencyContainer()

    // MARK: - Core Dependencies

    private var _coreDataService: BaseCoreDataService?
    private var _persistenceController: PersistenceController?

    // MARK: - Service Dependencies

    private var _teamService: TeamService?
    private var _athleteCRUDService: AthleteCRUDService?
    private var _skillManagementService: SkillManagementService?
    private var _scoringService: ScoringService?
    private var _analyticsService: PracticeAnalyticsService?
    private var _categoryService: SkillCategoryService?
    private var _routineCRUDService: RoutineCRUDService?

    // MARK: - ViewModel Dependencies

    private var _athleteViewModel: AthleteViewModel?
    private var _skillViewModel: SkillViewModel?
    private var _stuntGroupViewModel: StuntGroupViewModel?
    private var _routineViewModel: RoutineViewModel?
    private var _practiceTrackerViewModel: PracticeTrackerViewModel?
    private var _practiceSessionViewModel: PracticeSessionViewModel?
    private var _competitionViewModel: CompetitionViewModel?

    // MARK: - Initialization

    private init() {
        // Private initializer for singleton
    }

    // MARK: - Core Data Services

    var coreDataService: BaseCoreDataService {
        if let service = _coreDataService {
            return service
        }

        let service = BaseCoreDataService()
        _coreDataService = service
        return service
    }

    var persistenceController: PersistenceController {
        if let controller = _persistenceController {
            return controller
        }

        let controller = PersistenceController.shared
        _persistenceController = controller
        return controller
    }

    // MARK: - Business Services

    var teamService: TeamService {
        if let service = _teamService {
            return service
        }

        let service = TeamService(context: coreDataService.context)
        _teamService = service
        return service
    }

    var athleteCRUDService: AthleteCRUDService {
        if let service = _athleteCRUDService {
            return service
        }

        let service = AthleteCRUDService(context: coreDataService.context)
        _athleteCRUDService = service
        return service
    }

    var skillManagementService: SkillManagementService {
        if let service = _skillManagementService {
            return service
        }

        let service = SkillManagementService(context: coreDataService.context)
        _skillManagementService = service
        return service
    }

    var scoringService: ScoringService {
        if let service = _scoringService {
            return service
        }

        let service = ScoringService(context: coreDataService.context)
        _scoringService = service
        return service
    }

    var routineCRUDService: RoutineCRUDService {
        if let service = _routineCRUDService {
            return service
        }

        // Create the service with the shared context
        let service = RoutineCRUDService(context: coreDataService.context)
        _routineCRUDService = service
        return service
    }

    var categoryService: SkillCategoryService {
        if let service = _categoryService {
            return service
        }

        // SkillCategoryService is a singleton
        let service = SkillCategoryService.shared
        _categoryService = service
        return service
    }

    var analyticsService: PracticeAnalyticsService {
        if let service = _analyticsService {
            return service
        }

        let service = PracticeAnalyticsService()
        _analyticsService = service
        return service
    }

    // MARK: - ViewModels

    var athleteViewModel: AthleteViewModel {
        if let viewModel = _athleteViewModel {
            return viewModel
        }

        let viewModel = AthleteViewModel(coreDataService: coreDataService)
        _athleteViewModel = viewModel
        return viewModel
    }

    var skillViewModel: SkillViewModel {
        if let viewModel = _skillViewModel {
            return viewModel
        }

        let viewModel = SkillViewModel(coreDataService: coreDataService)
        _skillViewModel = viewModel
        return viewModel
    }

    var stuntGroupViewModel: StuntGroupViewModel {
        if let viewModel = _stuntGroupViewModel {
            return viewModel
        }

        let viewModel = StuntGroupViewModel(coreDataService: coreDataService)
        _stuntGroupViewModel = viewModel
        return viewModel
    }

    var routineViewModel: RoutineViewModel {
        if let viewModel = _routineViewModel {
            return viewModel
        }

        let viewModel = RoutineViewModel(
            categoryService: self.categoryService,
            routineCRUDService: self.routineCRUDService
        )
        _routineViewModel = viewModel
        return viewModel
    }

    var practiceTrackerViewModel: PracticeTrackerViewModel {
        if let viewModel = _practiceTrackerViewModel {
            return viewModel
        }

        let viewModel = PracticeTrackerViewModel(coreDataService: coreDataService)
        _practiceTrackerViewModel = viewModel
        return viewModel
    }

    var practiceSessionViewModel: PracticeSessionViewModel {
        if let viewModel = _practiceSessionViewModel {
            return viewModel
        }

        let viewModel = PracticeSessionViewModel(coreDataService: coreDataService)
        _practiceSessionViewModel = viewModel
        return viewModel
    }

    var competitionViewModel: CompetitionViewModel {
        if let viewModel = _competitionViewModel {
            return viewModel
        }

        let viewModel = CompetitionViewModel(coreDataService: coreDataService)
        _competitionViewModel = viewModel
        return viewModel
    }

    /// Create a TeamWorkspaceViewModel for a specific team
    /// Note: This is not cached because it requires team-specific context
    func createTeamWorkspaceViewModel(team: Team) -> TeamWorkspaceViewModel {
        // First, create the StuntsTabViewModel which is a dependency for the workspace
        let stuntsTabVM = createStuntsTabViewModel(team: team)

        let dependencies = TeamWorkspaceDependencies(
            athleteViewModel: self.athleteViewModel,
            stuntGroupViewModel: self.stuntGroupViewModel,
            skillViewModel: self.skillViewModel,
            routineViewModel: self.routineViewModel,
            practiceTrackerViewModel: self.practiceTrackerViewModel,
            stuntsTabViewModel: stuntsTabVM,
            competitionViewModel: self.competitionViewModel
        )

        // Now, create the TeamWorkspaceViewModel with all its dependencies
        let workspaceVM = TeamWorkspaceViewModel(
            team: team,
            dependencies: dependencies
        )

        return workspaceVM
    }

    /// Creates a StuntsTabViewModel for a specific team.
    /// This is not cached as it is team-specific.
    private func createStuntsTabViewModel(team: Team) -> StuntsTabViewModel {
        return StuntsTabViewModel(
            team: team,
            routine: team.routine,
            viewContext: coreDataService.context,
            skillViewModel: self.skillViewModel,
            stuntGroupViewModel: self.stuntGroupViewModel
        )
    }

    // MARK: - Test Support

    /// Reset all dependencies (useful for testing)
    func reset() {
        _coreDataService = nil
        _persistenceController = nil
        _teamService = nil
        _athleteCRUDService = nil
        _skillManagementService = nil
        _scoringService = nil
        _analyticsService = nil
        _categoryService = nil
        _routineCRUDService = nil
        _athleteViewModel = nil
        _skillViewModel = nil
        _stuntGroupViewModel = nil
        _routineViewModel = nil
        _practiceTrackerViewModel = nil
        _practiceSessionViewModel = nil
        _competitionViewModel = nil
    }

    /// Inject specific dependencies (useful for testing)
    func inject(coreDataService: BaseCoreDataService) {
        _coreDataService = coreDataService
        // Reset dependent services when core data service changes
        _teamService = nil
        _athleteCRUDService = nil
        _skillManagementService = nil
        _scoringService = nil
        _analyticsService = nil
        _categoryService = nil
        _routineCRUDService = nil
        // Reset view models when core data service changes
        _athleteViewModel = nil
        _skillViewModel = nil
        _stuntGroupViewModel = nil
        _routineViewModel = nil
        _practiceTrackerViewModel = nil
        _practiceSessionViewModel = nil
        _competitionViewModel = nil
    }
}

// MARK: - Convenience Extensions

extension DependencyContainer {
    /// Get a ViewModel with proper dependency injection
    func getViewModel<T: BaseViewModel>(_ type: T.Type) -> T {
        switch type {
        case is AthleteViewModel.Type:
            guard let viewModel = athleteViewModel as? T else {
                fatalError("Failed to cast AthleteViewModel to \(type)")
            }
            return viewModel
        case is SkillViewModel.Type:
            guard let viewModel = skillViewModel as? T else {
                fatalError("Failed to cast SkillViewModel to \(type)")
            }
            return viewModel
        case is StuntGroupViewModel.Type:
            guard let viewModel = stuntGroupViewModel as? T else {
                fatalError("Failed to cast StuntGroupViewModel to \(type)")
            }
            return viewModel
        case is RoutineViewModel.Type:
            guard let viewModel = routineViewModel as? T else {
                fatalError("Failed to cast RoutineViewModel to \(type)")
            }
            return viewModel
        case is PracticeTrackerViewModel.Type:
            guard let viewModel = practiceTrackerViewModel as? T else {
                fatalError("Failed to cast PracticeTrackerViewModel to \(type)")
            }
            return viewModel
        default:
            fatalError("Unknown ViewModel type: \(type)")
        }
    }

    /// Get a service with proper dependency injection
    func getService<T>(_ type: T.Type) -> T {
        switch type {
        case is TeamService.Type:
            guard let service = teamService as? T else {
                fatalError("Failed to cast TeamService to \(type)")
            }
            return service
        case is AthleteCRUDService.Type:
            guard let service = athleteCRUDService as? T else {
                fatalError("Failed to cast AthleteCRUDService to \(type)")
            }
            return service
        case is SkillManagementService.Type:
            guard let service = skillManagementService as? T else {
                fatalError("Failed to cast SkillManagementService to \(type)")
            }
            return service
        case is ScoringService.Type:
            guard let service = scoringService as? T else {
                fatalError("Failed to cast ScoringService to \(type)")
            }
            return service
        case is PracticeAnalyticsService.Type:
            guard let service = analyticsService as? T else {
                fatalError("Failed to cast PracticeAnalyticsService to \(type)")
            }
            return service
        case is SkillCategoryService.Type:
            guard let service = categoryService as? T else {
                fatalError("Failed to cast SkillCategoryService to \(type)")
            }
            return service
        case is RoutineCRUDService.Type:
            guard let service = routineCRUDService as? T else {
                fatalError("Failed to cast RoutineCRUDService to \(type)")
            }
            return service
        default:
            fatalError("Unknown service type: \(type)")
        }
    }
}
