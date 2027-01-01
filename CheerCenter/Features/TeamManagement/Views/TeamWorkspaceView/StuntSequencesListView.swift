import SwiftUI

/// A view that displays stunt sequences as a matrix of skills and stunt groups.
struct StuntSequencesListView: View {
    let suggestedSequences: [(sectionName: String, skills: [Skill])]
    let onCreateSmartSequence: (String, String, [Skill]) -> Void
    let sequences: [Skill]
    let stuntGroups: [StuntGroup]
    let teamSize: Int
    let onAddSection: () -> Void
    let onAddSkill: (Skill) -> Void  // Pass the sequence Skill object
    let onMoveSkill: (IndexSet, Int, Skill) -> Void
    let onDeleteSkill: (IndexSet, Skill) -> Void
    let onDeleteSequence: (Skill) -> Void
    let onToggleStuntAssignment: (Skill, StuntGroup) -> Void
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
                                .accessibilityHidden(true)
                            Text("New Sequence")
                        }
                        .font(.subheadline)
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(.horizontal)

                // Smart Suggestions
                if !suggestedSequences.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Smart Suggestions")
                            .font(.headline)
                            .padding(.horizontal)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 16) {
                                ForEach(suggestedSequences, id: \.sectionName) { suggestion in
                                    SuggestionCard(
                                        sectionName: suggestion.sectionName,
                                        skills: suggestion.skills
                                    ) {
                                            onCreateSmartSequence(
                                                "\(suggestion.sectionName) Sequence",
                                                suggestion.sectionName,
                                                suggestion.skills
                                            )
                                    }
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                    .padding(.bottom, 8)
                }

                // Conditional content based on data availability
                if sequences.isEmpty && suggestedSequences.isEmpty {
                    // Empty state when no sections exist
                    EmptyStateView(
                        systemImage: "square.grid.3x3.fill",
                        title: "No Stunt Sequences",
                        message:
                            "Create a sequence to start organizing your routine's stunt skills.",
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
                        actionTitle: "Create Group",
                        action: onAddGroup
                    )
                    .padding(.top, 40)
                } else {
                    // Main content: instructions and the list of section matrices
                    VStack(alignment: .leading, spacing: 12) {
                        if sequences.isEmpty {
                            Text("No active sequences. Use a suggestion above or create a new one.")
                                .foregroundColor(.secondary)
                                .padding(.horizontal)
                        } else {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("How Sequences Work")
                                    .font(.headline)
                                    .padding(.horizontal)

                                VStack(alignment: .leading, spacing: 6) {
                                    Label(
                                        "Create a sequence to group related stunt skills",
                                        systemImage: "1.circle.fill")
                                    Label(
                                        "Add skills to the sequence in order",
                                        systemImage: "2.circle.fill")
                                    Label(
                                        "Assign stunt groups to each skill in the matrix",
                                        systemImage: "3.circle.fill")
                                }
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .padding(.horizontal)
                            }
                            .padding(.vertical, 8)
                            .background(Color(UIColor.secondarySystemBackground))
                            .cornerRadius(AppConfiguration.UI.smallCornerRadius)
                            .padding(.horizontal)

                            Text("Tap a circle to assign or unassign a stunt group to a skill.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .padding(.horizontal)
                                .padding(.top, 4)

                            ForEach(sequences, id: \.objectID) { sequence in
                                SequenceMatrixView(
                                    sequence: sequence,
                                    groups: stuntGroups,
                                    skillViewModel: skillViewModel,
                                    viewContext: viewContext,
                                    teamSize: teamSize,
                                    onAddSkill: { onAddSkill(sequence) },
                                    onMoveSkill: { source, destination in
                                        onMoveSkill(source, destination, sequence)
                                    },
                                    onDeleteSkill: { indexSet in onDeleteSkill(indexSet, sequence)
                                    },
                                    onDeleteSequence: { onDeleteSequence(sequence) },
                                    onToggleAssignment: onToggleStuntAssignment
                                )
                            }
                        }
                    }
                }
            }
            .padding(.vertical)
        }
    }
}

private struct SuggestionCard: View {
    let sectionName: String
    let skills: [Skill]
    let onCreate: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "wand.and.stars")
                    .foregroundColor(AppConfiguration.Colors.primary)
                    .accessibilityHidden(true)
                Text("Suggested Sequence")
                    .overlineStyle()
                    .fontWeight(.bold)
                    .foregroundColor(AppConfiguration.Colors.primary)
            }

            Text(sectionName)
                .font(.headline)

            Text("\(skills.count) skills found")
                .font(.subheadline)
                .foregroundColor(.secondary)

            Button(action: onCreate) {
                Text("Create Sequence")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(AppConfiguration.Colors.primary)
        }
        .padding()
        .frame(width: 200)
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
        .overlay(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                .stroke(AppConfiguration.Colors.border, lineWidth: 1)
        )
    }
}
