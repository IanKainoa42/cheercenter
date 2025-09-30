import SwiftUI
import CoreData

struct ContentView: View {
    @StateObject private var selectionService = TeamManager.shared
    @StateObject private var performanceOptimizer = PerformanceOptimizer.shared
    
    var body: some View {
        Group {
            if let selectedTeam = selectionService.selectedTeam {
                TeamWorkspaceView(team: selectedTeam)
            } else {
                TeamSelectionView()
            }
        }
        .keyboardAware()
        .onAppear {
            // App is ready, no need for heavy initialization here
            print("🚀 ContentView appeared - App is ready")
        }
    }
}

#Preview {
    ContentView()
}
