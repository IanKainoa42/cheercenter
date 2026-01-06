import SwiftUI

/// Main content view that handles team selection and workspace navigation
struct ContentView: View {
    @EnvironmentObject private var appState: AppStateManager

    var body: some View {
        Group {
            if let selectedTeam = appState.selectedTeam {
                TeamWorkspaceView(team: selectedTeam)
            } else {
                TeamSelectionView { [weak appState] team in
                    appState?.switchTeam(team)
                }
            }
        }
        .environmentObject(appState.globalUIState) // Inject GlobalUIState
        // Inject ViewModels directly from DependencyContainer to ensure availability
        .environmentObject(DependencyContainer.shared.athleteViewModel)
        .environmentObject(DependencyContainer.shared.stuntGroupViewModel)
        .environmentObject(DependencyContainer.shared.routineViewModel)
        .environmentObject(DependencyContainer.shared.practiceTrackerViewModel) // Note: Maps to practiceSessionViewModel in AppState
        .environmentObject(DependencyContainer.shared.skillViewModel)
        .alert("Error", isPresented: $appState.globalUIState.showingError) {
            Button("OK") { appState.globalUIState.dismissError() }
        } message: {
            Text(appState.globalUIState.error?.localizedDescription ?? "An unknown error occurred")
        }
    }
}

// MARK: - View Extensions

extension View {
    // environmentObjects(from:) removed as it's no longer needed
}

#Preview {
    ContentView()
        .environmentObject(AppStateManager())
}
