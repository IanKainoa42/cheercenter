import SwiftUI
import CoreData

struct ContentView: View {
    @StateObject private var selectionService = TeamSelectionService.shared
    @StateObject private var performanceOptimizer = PerformanceOptimizer.shared
    @State private var isInitialLoad = true
    
    var body: some View {
        Group {
            if let selectedTeam = selectionService.selectedTeam {
                TeamWorkspaceView(team: selectedTeam)
            } else {
                TeamSelectionView()
            }
        }
        .onAppear {
            // Defer any heavy operations to avoid blocking initial UI
            if isInitialLoad {
                isInitialLoad = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                    // Any initialization that can be deferred
                }
            }
        }
    }
}

#Preview {
    ContentView()
}
