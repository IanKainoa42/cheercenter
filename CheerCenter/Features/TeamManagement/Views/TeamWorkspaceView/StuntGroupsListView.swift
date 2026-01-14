import SwiftUI

/// A view that displays a list of stunt groups for a team.
struct StuntGroupsListView: View {
    let stuntGroups: [StuntGroup]
    let routine: Routine?
    let team: Team
    let onAddGroup: () -> Void

    // These are passed down from the parent view (StuntsTab)
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @EnvironmentObject var skillViewModel: SkillViewModel
    
    @State private var searchText = ""
    @State private var showingDeleteConfirmation = false
    @State private var stuntGroupToDelete: StuntGroup?
    
    private var filteredStuntGroups: [StuntGroup] {
        guard !searchText.isEmpty else { return stuntGroups }
        return stuntGroups.filter { group in
            (group.name ?? "").localizedCaseInsensitiveContains(searchText) ||
            (group.flyer?.name ?? "").localizedCaseInsensitiveContains(searchText) ||
            (group.mainBase?.name ?? "").localizedCaseInsensitiveContains(searchText) ||
            (group.sideBase?.name ?? "").localizedCaseInsensitiveContains(searchText) ||
            (group.spotter?.name ?? "").localizedCaseInsensitiveContains(searchText) ||
            (group.frontSpot?.name ?? "").localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        List {
            if filteredStuntGroups.isEmpty && !searchText.isEmpty {
                // Search-specific empty state
                EmptyStateView(
                    systemImage: "magnifyingglass",
                    title: "No matches found",
                    message: "No stunt groups match '\(searchText)'",
                    actionTitle: nil,
                    action: nil
                )
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                .padding(.top, 20)
            } else if stuntGroups.isEmpty {
                // Display an empty state view if there are no stunt groups
                EmptyStateView(
                    systemImage: "person.3.fill",
                    title: "No Stunt Groups",
                    message: "Create stunt groups to assign to your stunt and toss skills",
                    actionTitle: "Add Stunt Group",
                    action: onAddGroup
                )
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                .padding(.top, 20)
            } else {
                // Display a card for each stunt group
                ForEach(filteredStuntGroups, id: \.objectID) { group in
                    StuntGroupCard(
                        stuntGroup: group,
                        routine: routine,
                        stuntGroupViewModel: stuntGroupViewModel,
                        onDelete: {
                            // Wire up the delete action to the confirmation dialog
                            stuntGroupToDelete = group
                            showingDeleteConfirmation = true
                        }
                    )
                    .padding(.top, 40)
                } else if stuntGroups.isEmpty {
                    // Display an empty state view if there are no stunt groups
                    EmptyStateView(
                        systemImage: "person.3.fill",
                        title: "No Stunt Groups",
                        message: "Create stunt groups to assign to your stunt and toss skills",
                        actionTitle: "Add Stunt Group",
                        action: onAddGroup
                    )
                    .padding(.top, 40)
                } else {
                    // Display a card for each stunt group
                    ForEach(filteredStuntGroups, id: \.objectID) { group in
                        StuntGroupCard(
                            stuntGroup: group,
                            routine: routine,
                            stuntGroupViewModel: stuntGroupViewModel,
                            onDelete: {
                                stuntGroupToDelete = group
                                showingDeleteConfirmation = true
                            }
                        )
                    }
                }
            }
        }
        .listStyle(.plain)
        .searchable(text: $searchText, prompt: "Search groups or members...")
        .confirmationDialog(
            "Delete Stunt Group",
            isPresented: $showingDeleteConfirmation,
            titleVisibility: .visible,
            presenting: stuntGroupToDelete
        ) { group in
            Button("Delete", role: .destructive) {
                Task {
                    try? await stuntGroupViewModel.deleteStuntGroup(group)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: { group in
            Text("Are you sure you want to delete '\(group.name ?? "this group")'? This action cannot be undone.")
        }
    }
}
