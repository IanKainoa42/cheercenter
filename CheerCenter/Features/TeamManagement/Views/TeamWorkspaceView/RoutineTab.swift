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
    // Use the test stack and mock factory for a rich, isolated preview
    let context = SharedTestCoreDataStack.shared.managedObjectContext
    let factory = MockDataFactory(context: context)
    
    // Create a team with a routine and skills for the preview
    let team = factory.createCompleteTeam(name: "Preview Team", skillCount: 8)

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
