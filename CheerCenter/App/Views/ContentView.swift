import SwiftUI

/// Main content view that handles team selection and workspace navigation
struct ContentView: View {
    @EnvironmentObject private var appState: AppStateManager

    var body: some View {
        Group {
            if let selectedTeam = appState.selectedTeam {
                TeamWorkspaceView(team: selectedTeam)
                    .environmentObjects(from: appState)
            } else {
                TeamSelectionView { [weak appState] team in
                    appState?.switchTeam(team)
                }
            }
        }
        .environmentObject(appState.globalUIState) // Inject GlobalUIState
        .alert("Error", isPresented: $appState.globalUIState.showingError) {
            Button("OK") { appState.globalUIState.dismissError() }
        } message: {
            Text(appState.globalUIState.error?.localizedDescription ?? "An unknown error occurred")
        }
    }
}

// MARK: - View Extensions

extension View {
    /// Convenience method to apply all environment objects from AppStateManager
    func environmentObjects(from appState: AppStateManager) -> some View {
        var view = AnyView(self)

        if let athleteVM = appState.athleteViewModel {
            view = AnyView(view.environmentObject(athleteVM))
        }
        if let stuntGroupVM = appState.stuntGroupViewModel {
            view = AnyView(view.environmentObject(stuntGroupVM))
        }
        if let routineVM = appState.routineViewModel {
            view = AnyView(view.environmentObject(routineVM))
        }
        if let practiceSessionVM = appState.practiceSessionViewModel {
            view = AnyView(view.environmentObject(practiceSessionVM))
        }
        if let skillVM = appState.skillViewModel {
            view = AnyView(view.environmentObject(skillVM))
        }

        return view
    }
}

#Preview {
    ContentView()
        .environmentObject(AppStateManager())
}
