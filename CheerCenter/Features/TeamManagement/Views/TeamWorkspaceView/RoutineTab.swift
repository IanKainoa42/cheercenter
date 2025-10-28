import CoreData
import Foundation
import SwiftUI

struct RoutineTab: View {
    let team: Team
    let routine: Routine?
    @ObservedObject var skillViewModel: SkillViewModel
    @ObservedObject var routineViewModel: RoutineViewModel
    let onSwitchTeam: () -> Void

    init(team: Team, routine: Routine?, onSwitchTeam: @escaping () -> Void, skillViewModel: SkillViewModel, routineViewModel: RoutineViewModel) {
        self.team = team
        self.routine = routine
        self.onSwitchTeam = onSwitchTeam
        self.skillViewModel = skillViewModel
        self.routineViewModel = routineViewModel
    }

    var body: some View {
        Group {
            if let routine = routine {
                UnifiedRoutineEditorView(routine: routine)
                    .environmentObject(skillViewModel)
            } else {
                noRoutineView
            }
        }
    }

    private var noRoutineView: some View {
        EmptyStateView(
            systemImage: "list.bullet.rectangle",
            title: "No Routine Yet",
            message: "Create a routine to start building your team's performance",
            actionTitle: "Create Routine"
        ) {
            Task {
                await routineViewModel.addRoutine(to: team)
            }
        }
    }
}

// MARK: - Preview

#Preview {
    let context = PersistenceController.preview.container.viewContext
    let team = Team(context: context)
    team.id = UUID()
    team.name = "Sample Team"
    team.level = 1
    team.createdDate = Date()
    
    let coreDataService = BaseCoreDataService(context: context)
    let skillViewModel = SkillViewModel(coreDataService: coreDataService)
    let routineViewModel = RoutineViewModel(coreDataService: coreDataService)
    
    return RoutineTab(
        team: team,
        routine: nil,
        onSwitchTeam: {},
        skillViewModel: skillViewModel,
        routineViewModel: routineViewModel
    ).environment(\.managedObjectContext, context)
}

