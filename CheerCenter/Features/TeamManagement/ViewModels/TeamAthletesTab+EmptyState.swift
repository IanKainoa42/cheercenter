import SwiftUI

/// A view that displays an empty state message for the athletes list.
/// It handles both the "no athletes" and "no search results" cases.
struct TeamAthletesEmptyStateView: View {
    let searchText: String
    let onAddAthlete: () -> Void

    var body: some View {
        // Using a List to contain the EmptyStateView ensures consistent background and styling.
        List {
            if !searchText.isEmpty {
                EmptyStateView(
                    systemImage: "magnifyingglass",
                    title: "No matches found",
                    message: "No athletes match '\(searchText)'",
                    actionTitle: nil,
                    action: nil
                )
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            } else {
                EmptyStateView(
                    systemImage: "person.3",
                    title: "No athletes yet",
                    message: "Add athletes to build your roster",
                    actionTitle: "Add Athlete",
                    action: onAddAthlete
                )
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }
        }
    }
}
