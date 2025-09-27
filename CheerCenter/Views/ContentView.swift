import SwiftUI
import CoreData

struct ContentView: View {
    @StateObject private var selectionService = TeamSelectionService.shared
    @StateObject private var performanceOptimizer = PerformanceOptimizer.shared
    
    var body: some View {
        Group {
            if let selectedTeam = selectionService.selectedTeam {
                TeamWorkspaceView(team: selectedTeam)
            } else {
                TeamSelectionView()
            }
        }
        .onAppear {
            // App is ready, no need for heavy initialization here
            print("🚀 ContentView appeared - App is ready")
        }
    }
}

#Preview {
    ContentView()
}
