import SwiftUI

struct ContentView: View {
    @StateObject private var teamViewModel = TeamViewModel()
    
    var body: some View {
        TeamListFocusedView()
            .environmentObject(teamViewModel)
    }
}

#Preview {
    ContentView()
}
