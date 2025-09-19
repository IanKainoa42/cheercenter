import SwiftUI
import CoreData

struct ContentView: View {
    @StateObject private var selectionService = TeamSelectionService.shared
    
    var body: some View {
        Group {
            if let selectedTeam = selectionService.selectedTeam {
                TeamWorkspaceView(team: selectedTeam)
            } else {
                TeamSelectionView()
            }
        }
        #if DEBUG
        .withGesturePerformanceOverlay()
        #endif
    }
}

#Preview {
    ContentView()
}
