import SwiftUI
import Combine

// MARK: - Navigation Coordinator

@MainActor
class NavigationCoordinator: ObservableObject {
    @Published var navigationPath = NavigationPath()
    @Published var presentedSheet: SheetType?
    @Published var presentedAlert: AlertType?
    
    // MARK: - Sheet Types
    
    enum SheetType: Identifiable {
        case addTeam
        case addAthlete(team: Team)
        case addRoutine(team: Team)
        case addSkill(routine: Routine, sectionName: String)
        case editSkill(skill: Skill)
        case addStuntGroup(team: Team)
        case editStuntGroup(stuntGroup: StuntGroup)
        case addPracticeSession(team: Team)
        case athleteAnalytics(athlete: Athlete)
        case skillAssignment(skill: Skill)
        case dynamicStuntPosition(skill: Skill, attemptNumber: Int?)
        
        var id: String {
            switch self {
            case .addTeam:
                return "add_team"
            case .addAthlete(let team):
                return "add_athlete_\(team.objectID)"
            case .addRoutine(let team):
                return "add_routine_\(team.objectID)"
            case .addSkill(let routine, let sectionName):
                return "add_skill_\(routine.objectID)_\(sectionName)"
            case .editSkill(let skill):
                return "edit_skill_\(skill.objectID)"
            case .addStuntGroup(let team):
                return "add_stunt_group_\(team.objectID)"
            case .editStuntGroup(let stuntGroup):
                return "edit_stunt_group_\(stuntGroup.objectID)"
            case .addPracticeSession(let team):
                return "add_practice_session_\(team.objectID)"
            case .athleteAnalytics(let athlete):
                return "athlete_analytics_\(athlete.objectID)"
            case .skillAssignment(let skill):
                return "skill_assignment_\(skill.objectID)"
            case .dynamicStuntPosition(let skill, let attemptNumber):
                return "dynamic_stunt_position_\(skill.objectID)_\(attemptNumber ?? 0)"
            }
        }
    }
    
    // MARK: - Alert Types
    
    enum AlertType: Identifiable {
        case error(String)
        case confirmation(String, String, () -> Void)
        case deleteConfirmation(String, () -> Void)
        
        var id: String {
            switch self {
            case .error(let message):
                return "error_\(message.hashValue)"
            case .confirmation(let title, let message, _):
                return "confirmation_\(title.hashValue)_\(message.hashValue)"
            case .deleteConfirmation(let item, _):
                return "delete_\(item.hashValue)"
            }
        }
    }
    
    // MARK: - Navigation Actions
    
    func navigate(to destination: any Hashable) {
        navigationPath.append(destination)
    }
    
    func navigateBack() {
        if !navigationPath.isEmpty {
            navigationPath.removeLast()
        }
    }
    
    func navigateToRoot() {
        navigationPath = NavigationPath()
    }
    
    // MARK: - Sheet Actions
    
    func presentSheet(_ sheet: SheetType) {
        presentedSheet = sheet
    }
    
    func dismissSheet() {
        presentedSheet = nil
    }
    
    // MARK: - Alert Actions
    
    func presentAlert(_ alert: AlertType) {
        presentedAlert = alert
    }
    
    func dismissAlert() {
        presentedAlert = nil
    }
    
    // MARK: - Convenience Methods
    
    func showError(_ message: String) {
        presentAlert(.error(message))
    }
    
    func showConfirmation(title: String, message: String, action: @escaping () -> Void) {
        presentAlert(.confirmation(title, message, action))
    }
    
    func showDeleteConfirmation(for item: String, action: @escaping () -> Void) {
        presentAlert(.deleteConfirmation(item, action))
    }
}

// MARK: - Environment Key

struct NavigationCoordinatorKey: EnvironmentKey {
    static let defaultValue = NavigationCoordinator()
}

extension EnvironmentValues {
    var navigationCoordinator: NavigationCoordinator {
        get { self[NavigationCoordinatorKey.self] }
        set { self[NavigationCoordinatorKey.self] = newValue }
    }
}

// MARK: - View Extension

extension View {
    func withNavigationCoordinator() -> some View {
        self.environmentObject(NavigationCoordinator())
    }
}
