import CoreData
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

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                if stuntGroups.isEmpty {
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
                    ForEach(stuntGroups, id: \.objectID) { group in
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
    }
}