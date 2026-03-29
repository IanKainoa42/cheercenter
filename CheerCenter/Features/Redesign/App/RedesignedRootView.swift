import SwiftUI

struct RedesignedRootView: View {
    var body: some View {
        TabView {
            Text("Home — Coming Soon")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(RedesignColors.background)
                .tabItem { Label("Home", systemImage: "chart.bar.fill") }

            Text("Routine — Coming Soon")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(RedesignColors.background)
                .tabItem { Label("Routine", systemImage: "list.clipboard.fill") }

            Text("Team — Coming Soon")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(RedesignColors.background)
                .tabItem { Label("Team", systemImage: "person.3.fill") }

            Text("Stats — Coming Soon")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(RedesignColors.background)
                .tabItem { Label("Stats", systemImage: "chart.line.uptrend.xyaxis") }
        }
        .tint(RedesignColors.stunts)
        .preferredColorScheme(.dark)
    }
}
