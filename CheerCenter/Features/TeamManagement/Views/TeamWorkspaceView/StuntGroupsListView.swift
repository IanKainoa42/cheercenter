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
        ScrollView {
            LazyVStack(spacing: 12) {
                if filteredStuntGroups.isEmpty && !searchText.isEmpty {
                    // Search-specific empty state
                    EmptyStateView(
                        systemImage: "magnifyingglass",
                        title: "No matches found",
                        message: "No stunt groups match '\(searchText)'",
                        actionTitle: nil,
                        action: nil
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
                        // Prepare data for the card
                        let assignedSkills = (group.skills as? Set<Skill> ?? []).sorted { ($0.name ?? "") < ($1.name ?? "") }
                        let memberCount = group.filledPositionsCount

                        StuntGroupCard(
                            stuntGroup: group,
                            routine: routine,
                            assignedSkills: assignedSkills,
                            memberCount: memberCount,
                            stuntGroupViewModel: stuntGroupViewModel,
                            onDelete: {
                                Task {
                                    try? await stuntGroupViewModel.deleteStuntGroup(group)
                                }
                            }
                        )
                    }
                }
            }
            .padding()
        }
        .searchable(text: $searchText, prompt: "Search groups or members...")
        .navigationDestination(for: StuntGroup.self) { group in
            EditStuntGroupView(stuntGroup: group, stuntGroupViewModel: stuntGroupViewModel)
        }
    }
}