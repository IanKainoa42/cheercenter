import CoreData
import SwiftUI

/// A reusable view that displays a list of skills using `StuntSkillCard`.
/// It can be configured with a custom empty state for different contexts (e.g., stunt skills, toss skills).
struct SkillListView: View {
    let skills: [Skill]
    let onAddSkill: () -> Void
    let onManageAssignments: (Skill) -> Void
    let onRefresh: (() async -> Void)?

    // Empty state configuration
    let emptyStateTitle: String
    let emptyStateMessage: String
    let emptyStateImage: String
    let emptyStateActionTitle: String

    // Environment objects are passed down from the parent view.
    @EnvironmentObject var skillViewModel: SkillViewModel
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    
    init(
        skills: [Skill],
        onAddSkill: @escaping () -> Void,
        onManageAssignments: @escaping (Skill) -> Void,
        emptyStateTitle: String,
        emptyStateMessage: String,
        emptyStateImage: String,
        emptyStateActionTitle: String,
        onRefresh: (() async -> Void)? = nil
    ) {
        self.skills = skills
        self.onAddSkill = onAddSkill
        self.onManageAssignments = onManageAssignments
        self.emptyStateTitle = emptyStateTitle
        self.emptyStateMessage = emptyStateMessage
        self.emptyStateImage = emptyStateImage
        self.emptyStateActionTitle = emptyStateActionTitle
        self.onRefresh = onRefresh
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                if skills.isEmpty {
                    // Display a configurable empty state view
                    EmptyStateView(
                        systemImage: emptyStateImage,
                        title: emptyStateTitle,
                        message: emptyStateMessage,
                        actionTitle: emptyStateActionTitle,
                        action: onAddSkill
                    )
                    .padding(.top, 40)
                } else {
                    // Display a card for each skill
                    ForEach(skills, id: \.objectID) { skill in
                        // Prepare data for the card
                        let assignedGroups = (skill.stuntGroups as? Set<StuntGroup> ?? []).sorted { ($0.name ?? "") < ($1.name ?? "") }
                        StuntSkillCard(
                            skill: skill,
                            assignedGroups: assignedGroups,
                            onManageAssignments: onManageAssignments
                        )
                    }
                }
            }
            .padding()
        }
        .refreshable {
            if let onRefresh = onRefresh {
                await onRefresh()
            }
        }
    }
}