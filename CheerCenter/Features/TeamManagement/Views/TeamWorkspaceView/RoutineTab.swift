import CoreData
import Foundation
import SwiftUI

struct RoutineTab: View {
    let team: Team
    let routine: Routine?
    @EnvironmentObject var skillViewModel: SkillViewModel
    @EnvironmentObject var routineViewModel: RoutineViewModel
    let onSwitchTeam: () -> Void

    var body: some View {
        NavigationStack {
            if let routine = routine {
                UnifiedRoutineEditorView(routine: routine)
                    .environmentObject(skillViewModel)
            } else {
                noRoutineView
            }
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button {
                    onSwitchTeam()
                } label: {
                    Label("Switch Team", systemImage: "arrow.uturn.backward")
                }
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
    
    let skillViewModel = SkillViewModel()
    let routineViewModel = RoutineViewModel()
    
    return RoutineTab(
        team: team, // Pass team and routine
        routine: nil
    )        {}
    .environment(\.managedObjectContext, context)
    .environmentObject(skillViewModel)
    .environmentObject(routineViewModel)
}
