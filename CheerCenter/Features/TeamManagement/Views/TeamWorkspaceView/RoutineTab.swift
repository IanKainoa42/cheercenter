import SwiftUI
import CoreData
import Foundation

struct RoutineTab: View {
    let team: Team
    let routine: Routine?
    @EnvironmentObject var appState: AppStateManager
    let onSwitchTeam: () -> Void

    var body: some View {
        NavigationStack {
            if let routine = routine {
                UnifiedRoutineEditorView(routine: routine)
                    .environmentObject(appState.skillViewModel)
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
                await appState.routineViewModel.addRoutine(to: team)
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
    
    return RoutineTab(
        team: team,
        routine: nil,
        onSwitchTeam: {}
    )
    .environment(\.managedObjectContext, context)
    .environmentObject(AppStateManager.shared)
}
