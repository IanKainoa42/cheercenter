import Combine
import CoreData
import Foundation
import SwiftUI

enum TeamTab: String, CaseIterable {
    case overview = "Overview"
    case athletes = "Athletes"
    case stuntGroups = "Stunt Groups"
    case routine = "Routine"
    case scoresheet = "Scoresheet"
    case practice = "Practice"
    case competition = "Competition"

    var navigationTitle: String {
        switch self {
        case .overview:
            return "Team"
        case .athletes:
            return "Athletes"
        case .stuntGroups:
            return "Stunt Groups"
        case .routine:
            return "Routine"
        case .scoresheet:
            return "Difficulty Scoresheet"
        case .practice:
            return "Practice Sessions"
        case .competition:
            return "Competitions"
        }
    }

    var tabTitle: String {
        switch self {
        case .scoresheet:
            return "Scoresheet"
        default:
            return rawValue
        }
    }

    var brandIcon: BrandIcon {
        switch self {
        case .overview:
            return .overview
        case .athletes:
            return .athletes
        case .stuntGroups:
            return .stuntGroups
        case .routine:
            return .routine
        case .scoresheet:
            return .scoresheet
        case .practice:
            return .practice
        case .competition:
            return .competition
        }
    }

    @available(*, deprecated, message: "Use brandIcon for template images.")
    var tabSystemImage: String {
        switch self {
        case .overview: return "house.fill"
        case .athletes: return "person.3"
        case .stuntGroups: return "person.3.fill"
        case .routine: return "list.bullet.rectangle"
        case .scoresheet: return "doc.text.fill"
        case .practice: return "play.circle.fill"
        case .competition: return "trophy"
        }
    }

    var accessibilityLabel: String {
        switch self {
        case .overview:
            return "Overview Tab"
        case .athletes:
            return "Team Athletes"
        case .stuntGroups:
            return "Stunt Groups"
        case .routine:
            return "Team Routine"
        case .scoresheet:
            return "Difficulty Scoresheet"
        case .practice:
            return "Practice Sessions"
        case .competition:
            return "Competitions"
        }
    }

    var accessibilityHint: String {
        switch self {
        case .overview:
            return ""
        case .athletes:
            return "View and manage team athletes"
        case .stuntGroups:
            return "Manage stunt groups and sections"
        case .routine:
            return "View and edit team routine"
        case .scoresheet:
            return "View difficulty scoring breakdown based on routine structure"
        case .practice:
            return "View and track practice sessions"
        case .competition:
            return "View and track competition results"
        }
    }
}

enum ActiveSheet: Identifiable {
    case addAthlete
    case editAthlete(Athlete)
    case assignSkills(Athlete)
    case addStuntGroup
    case settings
    case athleteAnalytics(Athlete)
    case multipleAthletesInspector(Set<UUID>)
    case editTeam(Team)

    var id: String {
        switch self {
        case .addAthlete: return "addAthlete"
        case .editAthlete(let athlete):
            return "editAthlete_\(athlete.id?.uuidString ?? "")"
        case .assignSkills(let athlete):
            return "assignSkills_\(athlete.id?.uuidString ?? "")"
        case .addStuntGroup: return "addStuntGroup"
        case .settings: return "settings"
        case .athleteAnalytics(let athlete):
            return "athleteAnalytics_\(athlete.id?.uuidString ?? "")"
        case .multipleAthletesInspector(let ids):
            let sortedIDs = ids.map { $0.uuidString }.sorted().joined()
            return "multipleAthletesInspector_\(sortedIDs.hashValue)"
        case .editTeam(let team):
            return "editTeam_\(team.id?.uuidString ?? "")"
        }
    }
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
    @Published var activeSheet: ActiveSheet? {
        didSet {
            handleActiveSheetChange(oldValue: oldValue, newValue: activeSheet)
        }
    }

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
        setupSheetObservations()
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

    private func setupSheetObservations() {
        // Observer for AthleteViewModel's selectedAthleteForAnalytics
        // This allows child views to trigger the sheet via the child view model
        athleteViewModel.selectedAthleteForAnalyticsPublisher
            .dropFirst()  // Ignore initial nil
            .sink { [weak self] athlete in
                guard let self = self else { return }
                if let athlete = athlete {
                    self.activeSheet = .athleteAnalytics(athlete)
                } else if case .athleteAnalytics = self.activeSheet {
                    // Only dismiss if we are currently showing analytics
                    // This prevents accidental dismissal of other sheets
                    self.activeSheet = nil
                }
            }
            .store(in: &cancellables)
    }

    private func handleActiveSheetChange(oldValue: ActiveSheet?, newValue: ActiveSheet?) {
        // When activeSheet becomes nil (dismissed), we might need to cleanup child view models
        if newValue == nil {
            if case .athleteAnalytics = oldValue {
                // Determine if we need to clear the child view model state
                // We only clear if it's not already nil (to avoid infinite loops from the sink above)
                if athleteViewModel.selectedAthleteForAnalytics != nil {
                    athleteViewModel.selectedAthleteForAnalytics = nil
                }
            }
        }
    }
}
