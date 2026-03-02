import SwiftUI

struct RoutineVisualLegendView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text("Routine Visualization Guide")
                        .font(.title)
                        .fontWeight(.bold)
                        .padding(.top)

                    Text("This guide explains the visual elements used in the Routine Editor to help you understand your routine structure at a glance.")
                        .foregroundColor(.secondary)

                    Divider()

                    // Structure Section
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Structure & Hierarchy")
                            .font(.headline)

                        legendRow(
                            icon: "folder.fill",
                            iconColor: .accentColor,
                            title: "Sections",
                            description: "Main divisions of your routine (e.g., Stunts, Pyramid, Tumbling)."
                        )

                        legendRow(
                            icon: "square.stack.3d.up.fill",
                            iconColor: AppConfiguration.Colors.primary,
                            title: "Sequences",
                            description: "Groups of related skills performed together (e.g., Stunt Sequence)."
                        )

                        legendRow(
                            icon: "doc.fill",
                            iconColor: .secondary,
                            title: "Skills",
                            description: "Individual elements or movements performed by athletes."
                        )

                        HStack(alignment: .top, spacing: 16) {
                            HStack(spacing: 0) {
                                Rectangle()
                                    .fill(Color.secondary.opacity(0.3))
                                    .frame(width: 2, height: 40)
                                Rectangle()
                                    .fill(Color.secondary.opacity(0.3))
                                    .frame(width: 16, height: 2)
                            }
                            .frame(width: 24)
                            .padding(.top, 4)

                            VStack(alignment: .leading, spacing: 4) {
                                Text("Connecting Lines")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                Text("Indicate parent-child relationships (e.g., skills within a sequence).")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }

                    Divider()

                    // Difficulty Section
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Difficulty Indicators")
                            .font(.headline)

                        Text("Colored badges indicate the difficulty level of each skill relative to the team's level.")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        difficultyRow(
                            difficulty: SkillConstants.Difficulty.levelAppropriate,
                            description: "Standard difficulty for this level."
                        )

                        difficultyRow(
                            difficulty: SkillConstants.Difficulty.advanced,
                            description: "Higher difficulty, earning more points."
                        )

                        difficultyRow(
                            difficulty: SkillConstants.Difficulty.elite,
                            description: "Maximum difficulty for this level."
                        )
                    }

                    Divider()

                    // Interaction Hints
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Interactions")
                            .font(.headline)

                        interactionRow(
                            icon: "hand.tap.fill",
                            title: "Tap to Select",
                            description: "Tap any item to view details or edit properties."
                        )

                        interactionRow(
                            icon: "arrow.up.and.down.and.arrow.left.and.right",
                            title: "Drag & Drop",
                            description: "Long press and drag to reorder skills or move them between sections."
                        )
                    }
                }
                .padding()
            }
            .navigationTitle("Help")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func legendRow(icon: String, iconColor: Color, title: String, description: String) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(iconColor)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }

    private func difficultyRow(difficulty: String, description: String) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Text(difficulty)
                .font(.caption2)
                .fontWeight(.medium)
                .foregroundColor(.white)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(DifficultyColorHelper.color(for: difficulty))
                .cornerRadius(AppConfiguration.UI.smallCornerRadius)
                .frame(width: 100, alignment: .leading) // Fixed width for alignment

            Text(description)
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 4)
        }
    }

    private func interactionRow(icon: String, title: String, description: String) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: icon)
                .font(.body)
                .foregroundColor(.secondary)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }
}

#Preview {
    RoutineVisualLegendView()
}
