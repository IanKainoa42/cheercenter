import CoreData
import SwiftUI

/// A view that displays routine sections as a matrix of skills and stunt groups.
struct StuntSectionsListView: View {
    let sections: [(name: String, skills: [Skill])]
    let stuntGroups: [StuntGroup]
    let onAddSection: () -> Void
    let onAddSkill: (String) -> Void
    let onAddGroup: () -> Void

    // These are passed down from the parent view (StuntsTab)
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.managedObjectContext) private var viewContext

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 20) {
                // Header with add section button
                HStack {
                    Text("Routine Sections")
                        .font(.headline)
                    Spacer()
                    Button(action: onAddSection) {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                            Text("New Section")
                        }
                        .font(.subheadline)
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(.horizontal)

                // Conditional content based on data availability
                if sections.isEmpty {
                    // Empty state when no sections exist
                    EmptyStateView(
                        systemImage: "square.grid.3x3.fill",
                        title: "No Sections",
                        message: "Create a section to start organizing your routine",
                        actionTitle: "Create Section",
                        action: onAddSection
                    )
                    .padding(.top, 40)
                } else if stuntGroups.isEmpty {
                    // Empty state when no stunt groups exist
                    EmptyStateView(
                        systemImage: "person.3.fill",
                        title: "No Stunt Groups",
                        message: "Create stunt groups to assign to skills",
                        actionTitle: "Add Stunt Group",
                        action: onAddGroup
                    )
                    .padding(.top, 40)
                } else {
                    // Main content: instructions and the list of section matrices
                    Text("Tap a square to assign or unassign a stunt group to a skill.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.horizontal)

                    ForEach(Array(sections.enumerated()), id: \.offset) { index, section in
                        SectionMatrixView(
                            sectionName: section.name,
                            skills: section.skills,
                            groups: stuntGroups,
                            skillViewModel: skillViewModel,
                            viewContext: viewContext
                        ) {
                            onAddSkill(section.name)
                        }
                    }
                }
            }
            .padding(.vertical)
        }
    }
}
