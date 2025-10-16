import CoreData
import Foundation
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var appState: AppStateManager
    
    var body: some View {
        Group {
            if let selectedTeam = appState.selectedTeam {
                TeamWorkspaceView(
                    team: selectedTeam,
                    viewModel: TeamWorkspaceViewModel(
                        athleteViewModel: appState.athleteViewModel,
                        stuntGroupViewModel: appState.stuntGroupViewModel,
                        onSwitchTeam: { appState.clearSelection() }
                    )
                )
                .environmentObject(appState.athleteViewModel)
                .environmentObject(appState.stuntGroupViewModel)
                    .environmentObject(appState.routineViewModel)
                    .environmentObject(appState.practiceSessionViewModel)
                    .environmentObject(appState.skillViewModel)
                    .fixNavigationBarConstraints()
            } else {
                TeamSelectionView(onTeamSelected: { team in
                    appState.switchTeam(team)
                })
                .fixNavigationBarConstraints()
            }
        }
        .alert("Error", isPresented: $appState.showingError) {
            Button("OK") {
                appState.dismissError()
            }
        } message: {
            Text(appState.errorMessage ?? "An unknown error occurred")
        }
        .onAppear {
            print("🚀 ContentView appeared - App is ready")
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(AppStateManager())
}
