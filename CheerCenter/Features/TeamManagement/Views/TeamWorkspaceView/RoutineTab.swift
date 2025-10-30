import CoreData
import Foundation
import SwiftUI

struct RoutineTab: View {
    let team: Team
    private var routine: Routine? { team.routine }
    @EnvironmentObject var skillViewModel: SkillViewModel
    @EnvironmentObject var routineViewModel: RoutineViewModel
    let onSwitchTeam: () -> Void

    var body: some View {
        Group {
            if let routine = routine {
                UnifiedRoutineEditorView(routine: routine)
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

#Preview("RoutineTab") {
    let context = PersistenceController.preview.container.viewContext
    let team = Team(context: context)
    team.id = UUID()
    team.name = "Sample Team"
    team.level = 1
    team.createdDate = Date()

    // Initialize services and view models for preview
    let coreDataService = BaseCoreDataService(context: context)
    let skillViewModel = SkillViewModel(coreDataService: coreDataService)
    let routineCRUD = RoutineCRUDService(context: context)
    let routineViewModel = RoutineViewModel(
        coreDataService: coreDataService,
        categoryService: CategoryService.shared,
        routineCRUDService: routineCRUD
    )

    return RoutineTab(
        team: team,
        onSwitchTeam: {}
    )
    .environment(\.managedObjectContext, context)
    .environmentObject(skillViewModel)
    .environmentObject(routineViewModel)
}
