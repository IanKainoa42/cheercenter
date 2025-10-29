import CoreData
import SwiftUI

/// A view that displays a list of stunt skills for a team.
struct StuntSkillsListView: View {
    let skills: [Skill]
    let onAddSkill: () -> Void

    // These are passed down from the parent view (StuntsTab)
    @EnvironmentObject var skillViewModel: SkillViewModel
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                if skills.isEmpty {
                    // Display an empty state view if there are no stunt skills
                    EmptyStateView(
                        systemImage: "star.fill",
                        title: "No Stunt Skills",
                        message: "Add stunt skills to your routine from the Routine tab",
                        actionTitle: "Add Stunt Skill",
                        action: onAddSkill
                    )
                    .padding(.top, 40)
                } else {
                    // Display a card for each stunt skill
                    ForEach(skills, id: \.objectID) { skill in
                        StuntSkillCard(skill: skill)
                        // The environment objects are automatically available to StuntSkillCard
                        // because they are present in this view's environment.
                    }
                }
            }
            .padding()
        }
    }
}