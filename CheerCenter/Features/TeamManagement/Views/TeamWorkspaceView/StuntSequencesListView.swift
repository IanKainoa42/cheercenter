import CoreData
import SwiftUI

/// A view that displays stunt sequences as a matrix of skills and stunt groups.
struct StuntSequencesListView: View {
    let sequences: [(name: String, skills: [Skill])]
    let stuntGroups: [StuntGroup]
    let onAddSection: () -> Void
    let onAddSkill: (String) -> Void
    let onAddGroup: () -> Void

    // These are passed down from the parent view (StuntsTab)
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.managedObjectContext) private var viewContext

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header with add section button
                HStack {
                    Text("Stunt Sequences")
                        .font(.headline)
                    Spacer()
                    Button(action: onAddSection) {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                            Text("New Sequence")
                        }
                        .font(.subheadline)
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(.horizontal)

                // Conditional content based on data availability
                if sequences.isEmpty {
                    // Empty state when no sections exist
                    EmptyStateView(
                        systemImage: "square.grid.3x3.fill",
                        title: "No Stunt Sequences",
                        message: "Create a sequence to start organizing your routine's stunt skills.",
                        actionTitle: "Create Sequence",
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

                    ForEach(Array(sequences.enumerated()), id: \.offset) { _, sequence in
                        SequenceMatrixView(
                            sequenceName: sequence.name,
                            skills: sequence.skills,
                            groups: stuntGroups,
                            skillViewModel: skillViewModel,
                            viewContext: viewContext,
                            onAddSkill: { onAddSkill(sequence.name) }
                        )
                    }
                }
            }
            .padding(.vertical)
        }
    }
}