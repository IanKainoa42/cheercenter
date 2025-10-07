import SwiftUI
import CoreData
import Foundation

struct ContentView: View {
    @StateObject private var appState = AppStateManager.shared
    
    var body: some View {
        Group {
            if let selectedTeam = appState.selectedTeam {
                TeamWorkspaceView(team: selectedTeam)
            } else {
                TeamSelectionView()
            }
        }
        .environmentObject(appState)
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
}
