import SwiftUI

/// A view that displays an empty state message for the athletes list.
/// It handles both the "no athletes" and "no search results" cases.
struct TeamAthletesEmptyStateView: View {
    let searchText: String
    let teamSize: Int
    let onAddAthlete: () -> Void

    var body: some View {
        // Using a ScrollView instead of List to avoid layout conflicts within TabView
        // while still allowing for vertical scrolling if needed on smaller screens.
        ScrollView {
            VStack {
                if !searchText.isEmpty {
                    EmptyStateView(
                        systemImage: "magnifyingglass",
                        title: "No matches found",
                        message: "No athletes match '\(searchText)'",
                        actionTitle: nil,
                        action: nil
                    )
                } else {
                    EmptyStateView(
                        systemImage: "person.3",
                        title: "No athletes yet",
                        message: teamSize > 0
                            ? "Team size is set to \(teamSize). Add named athletes only when you want individual assignments and stats."
                            : "Add athletes to build your roster",
                        actionTitle: "Add Athlete",
                        action: onAddAthlete
                    )
                }
            }
            .padding(.top, 40)
        }
    }
}
