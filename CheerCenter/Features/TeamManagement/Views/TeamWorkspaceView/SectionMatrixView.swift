import CoreData
import SwiftUI

// MARK: - Section Matrix View

struct SectionMatrixView: View {
    let sectionName: String
    let skills: [Skill]
    let groups: [StuntGroup]
    let skillViewModel: SkillViewModel
    let viewContext: NSManagedObjectContext
    let onAddSkill: () -> Void

    private var assignmentStats: (assigned: Int, total: Int) {
        calculateMatrixAssignmentStats(skills: skills, groups: groups)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(sectionName)
                    .font(.headline)

                Spacer()

                let stats = assignmentStats
                HStack(spacing: 4) {
                    Image(
                        systemName: stats.assigned == stats.total
                            ? "checkmark.circle.fill" : "exclamationmark.circle"
                    )
                    .foregroundColor(stats.assigned == stats.total ? .green : .orange)
                    Text("\(stats.assigned)/\(stats.total) Assigned")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(.trailing, 8)

                Button(action: onAddSkill) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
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
                ScrollView([.horizontal, .vertical]) {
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
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color(UIColor.secondarySystemBackground))
                )
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal)
            }
        }
        .padding(.vertical)
    }
}
