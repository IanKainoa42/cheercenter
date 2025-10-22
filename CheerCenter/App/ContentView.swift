import SwiftUI
import CoreData

/// Main content view that handles team selection and workspace navigation
struct ContentView: View {
    @EnvironmentObject private var appState: AppStateManager
    @State private var workspaceViewModel: TeamWorkspaceViewModel?
    
    var body: some View {
        Group {
            if let selectedTeam = appState.selectedTeam {
                TeamWorkspaceView(
                    team: selectedTeam,
                    viewModel: workspaceViewModel ?? createViewModel()
                )
                .environmentObjects(from: appState)
            } else {
                TeamSelectionView { [weak appState] team in
                    appState?.switchTeam(team)
                }
            }
        }
        .alert("Error", isPresented: $appState.showingError) {
            Button("OK") { appState.dismissError() }
        } message: {
            Text(appState.errorMessage ?? "An unknown error occurred")
        }
        .onAppear {
            initializeViewModelIfNeeded()
        }
    }
    
    private func initializeViewModelIfNeeded() {
        guard workspaceViewModel == nil else { return }
        
        workspaceViewModel = TeamWorkspaceViewModel(
            athleteViewModel: appState.athleteViewModel,
            stuntGroupViewModel: appState.stuntGroupViewModel,
            skillViewModel: appState.skillViewModel,
            routineViewModel: appState.routineViewModel,
            onSwitchTeam: { [weak appState] in appState?.clearSelection() }
        )
    }
    
    private func createViewModel() -> TeamWorkspaceViewModel {
        let viewModel = TeamWorkspaceViewModel(
            athleteViewModel: appState.athleteViewModel,
            stuntGroupViewModel: appState.stuntGroupViewModel,
            skillViewModel: appState.skillViewModel,
            routineViewModel: appState.routineViewModel,
            onSwitchTeam: { [weak appState] in appState?.clearSelection() }
        )
        workspaceViewModel = viewModel
        return viewModel
    }
}

// MARK: - View Extensions

extension View {
    /// Convenience method to apply all environment objects from AppStateManager
    func environmentObjects(from appState: AppStateManager) -> some View {
        self
            .environmentObject(appState.athleteViewModel)
            .environmentObject(appState.stuntGroupViewModel)
            .environmentObject(appState.routineViewModel)
            .environmentObject(appState.practiceSessionViewModel)
            .environmentObject(appState.skillViewModel)
    }
}

#Preview {
    ContentView()
        .environmentObject(AppStateManager())
}
