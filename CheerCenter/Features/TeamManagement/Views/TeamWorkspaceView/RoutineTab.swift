import CoreData
import Foundation
import SwiftUI

struct RoutineTab: View {
    let team: Team
    private var routine: Routine? { team.routine }
    @EnvironmentObject var skillViewModel: SkillViewModel
    @EnvironmentObject var routineViewModel: RoutineViewModel

    @State private var showingRoutineWizard = false

    var body: some View {
        Group {
            if let routine = routine {
                UnifiedRoutineEditorView(routine: routine)
            } else {
                noRoutineView
            }
        }
        .sheet(isPresented: $showingRoutineWizard) {
            RoutineProgressionView(team: team)
                .environmentObject(routineViewModel)
                .environmentObject(skillViewModel)
        }
    }

    private var noRoutineView: some View {
        EmptyStateView(
            systemImage: "list.bullet.rectangle",
            title: "No Routine Yet",
            message: "Create a routine to start building your team's performance",
            actionTitle: "Create Routine"
        ) {
            showingRoutineWizard = true
        }
    }
}

private enum RoutineTab_Previews {
    @MainActor
    static func makePreview() -> (
        context: NSManagedObjectContext, team: Team, skillViewModel: SkillViewModel,
        routineViewModel: RoutineViewModel
    ) {
        let controller = PersistenceController(inMemory: true)
        let context = controller.container.viewContext

        let team = Team(context: context)
        team.id = UUID()
        team.name = "Preview Team"
        team.level = 1
        team.createdDate = Date()

        let routine = Routine(context: context)
        routine.id = UUID()
        routine.createdDate = Date()
        routine.team = team

        // Create some sample skills
        for i in 1...5 {
            let skill = Skill(context: context)
            skill.id = UUID()
            skill.name = "Skill \(i)"
            skill.difficulty = "Level 1"
            skill.sectionName = "Stunts"
            skill.sectionOrder = Int16(i)
            skill.routine = routine
        }

        try? context.save()

        let coreDataService = BaseCoreDataService(context: context)
        let skillViewModel = SkillViewModel(coreDataService: coreDataService)
        let routineCRUD = RoutineCRUDService(context: context)
        let routineViewModel = RoutineViewModel(
            coreDataService: coreDataService,
            categoryService: CategoryService.shared,
            routineCRUDService: routineCRUD
        )

        return (context, team, skillViewModel, routineViewModel)
    }
}

// MARK: - Preview

#if DEBUG
    #Preview("RoutineTab") {
        RoutineTabPreviewWrapper()
    }

    @MainActor
    private struct RoutineTabPreviewWrapper: View {
        private let preview = RoutineTab_Previews.makePreview()

        var body: some View {
            RoutineTab(
                team: preview.team
            )
            .environment(\.managedObjectContext, preview.context)
            .environmentObject(preview.skillViewModel)
            .environmentObject(preview.routineViewModel)
        }
    }
#endif
