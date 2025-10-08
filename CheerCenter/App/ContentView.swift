import SwiftUI
import CoreData
import Foundation

struct ContentView: View {
    @EnvironmentObject private var appState: AppStateManager
    
    var body: some View {
        Group {
            if let selectedTeam = appState.selectedTeam {
                TeamWorkspaceView(team: selectedTeam)
            } else {
                TeamSelectionView()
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
        .environmentObject(AppStateManager.shared)
}
