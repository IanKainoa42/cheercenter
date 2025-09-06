import SwiftUI

struct ContentView: View {
    @StateObject private var teamViewModel = TeamViewModel()
    
    var body: some View {
        NavigationView {
            TeamListView()
                .environmentObject(teamViewModel)
        }
    }
}

#Preview {
    ContentView()
}
