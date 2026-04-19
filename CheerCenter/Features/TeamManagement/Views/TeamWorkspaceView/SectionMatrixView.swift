import CoreData
import SwiftUI

// MARK: - Section Matrix View

struct SectionMatrixView: View {
    let sectionName: String
    let skills: [Skill]
    let groups: [StuntGroup]
    let skillViewModel: SkillViewModel
    let viewContext: NSManagedObjectContext
    let teamSize: Int
    let onAddSkill: () -> Void

    @State private var difficultyStatus: SectionDifficultyStatus?

    private func recalculateStats() {
        // Determine section type from name
        let lowercasedName = sectionName.lowercased()

        if lowercasedName.contains("pyramid") {
            difficultyStatus = SectionDifficultyCalculations.calculatePyramidsDifficulty(
                skills: skills,
                teamSize: teamSize
            )
        } else if lowercasedName.contains("toss") {
            difficultyStatus = SectionDifficultyCalculations.calculateTossesDifficulty(
                skills: skills,
                teamSize: teamSize
            )
        } else {
            // Default to stunts
            difficultyStatus = SectionDifficultyCalculations.calculateStuntsDifficulty(
                skills: skills,
                teamSize: teamSize
            )
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(sectionName)
                    .font(.headline)

                Spacer()

                if let status = difficultyStatus {
                    HStack(spacing: 4) {
                        Image(
                            systemName: status.isMaxed
                                ? "checkmark.circle.fill" : "exclamationmark.circle"
                        )
                        .foregroundColor(status.isMaxed ? .green : .orange)

                        VStack(alignment: .trailing, spacing: 2) {
                            Text(status.formattedScore)
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(.primary)
                            Text(status.skillsNeeded)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.trailing, 8)
                }

                Button(action: onAddSkill) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                            .accessibilityHidden(true)
                        Text("Add Skill")
                    }
                    .font(.caption)
                }
                .buttonStyle(.bordered)
            }
            .padding(.horizontal)

            if skills.isEmpty {
                EmptyStateView(
                    systemImage: "star.circle",
                    title: "No Skills",
                    message: "Add skills to this section",
                    actionTitle: "Add Skill"
                ) {
                    onAddSkill()
                }
                .padding()
            } else {
                ScrollView(.vertical, showsIndicators: true) {
                    VStack(alignment: .leading, spacing: 8) {
                        StuntMatrixHeaderRow(groups: groups)

                        ForEach(skills, id: \.objectID) { skill in
                            StuntMatrixSkillRow(
                                skill: skill,
                                groups: groups,
                                skillViewModel: skillViewModel,
                                viewContext: viewContext,
                                onToggleAssignment: nil
                            )
                        }
                    }
                    .padding()
                }
                .background(
                    RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                        .fill(Color(UIColor.secondarySystemBackground))
                )
                .clipShape(RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius))
                .padding(.horizontal)
            }
        }
        .padding(.vertical)
        .onAppear {
            recalculateStats()
        }
        .onChange(of: skills.count) { _, _ in
            recalculateStats()
        }
        .onReceive(
            NotificationCenter.default.publisher(for: Notification.Name.skillAssignmentChanged)
        ) { _ in
            recalculateStats()
        }
    }
}
