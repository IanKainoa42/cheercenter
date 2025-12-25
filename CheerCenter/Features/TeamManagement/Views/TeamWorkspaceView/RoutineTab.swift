import CoreData
import Foundation
import SwiftUI

struct RoutineTab: View {
    let team: Team
    private var routine: Routine? { team.routine }
    @EnvironmentObject var skillViewModel: SkillViewModel
    @EnvironmentObject var routineViewModel: RoutineViewModel
    @Environment(\.managedObjectContext) private var viewContext

    @State private var isCreatingRoutine = false
    @State private var errorMessage: String?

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
        Group {
            if isCreatingRoutine {
                VStack(spacing: 16) {
                    ProgressView()
                    Text("Creating routine...")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            } else {
                VStack(spacing: 16) {
                    if let errorMessage = errorMessage {
                        VStack(spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.title2)
                                .foregroundColor(.red)
                            Text(errorMessage)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                        }
                        .padding()
                        .background(Color.red.opacity(0.1))
                        .cornerRadius(8)
                    }
                    
                    EmptyStateView(
                        systemImage: "list.bullet.rectangle",
                        title: "No Routine Yet",
                        message: "Create a routine to start building your team's performance",
                        actionTitle: "Create Routine"
                    ) {
                        createRoutine()
                    }
                }
            }
        }
    }

    private func createRoutine() {
        isCreatingRoutine = true
        errorMessage = nil
        Task { @MainActor in
            await routineViewModel.addRoutine(to: team)

            // Refresh the view context to pick up the new routine
            // The routine is created in a background context, so we need to refresh
            viewContext.refresh(team, mergeChanges: true)
            isCreatingRoutine = false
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
