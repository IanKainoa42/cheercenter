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
        let total = skills.count * groups.count
        let assigned = skills.reduce(0) { count, skill in
            let skillGroups = skill.stuntGroups as? Set<StuntGroup> ?? []
            // Count how many of the displayed groups are assigned to this skill
            let relevantAssignments = skillGroups.filter { group in
                groups.contains { $0.objectID == group.objectID }
            }
            return count + relevantAssignments.count
        }
        return (assigned, total)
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
                        StuntSectionsHeaderRow(groups: groups)

                        ForEach(skills, id: \.objectID) { skill in
                            StuntSectionsRow(
                                skill: skill,
                                groups: groups,
                                skillViewModel: skillViewModel,
                                viewContext: viewContext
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

// MARK: - Stunt Sections Matrix Components

private struct StuntSectionsHeaderRow: View {
    let groups: [StuntGroup]

    var body: some View {
        HStack(spacing: 12) {
            Text("Skill")
                .font(.caption.weight(.semibold))
                .frame(width: 160, alignment: .leading)

            ForEach(groups, id: \.objectID) { group in
                Text(group.name ?? "Group")
                    .font(.caption.weight(.semibold))
                    .frame(width: 72)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }
        }
    }
}

private struct StuntSectionsRow: View {
    @ObservedObject var skill: Skill
    let groups: [StuntGroup]
    let skillViewModel: SkillViewModel
    let viewContext: NSManagedObjectContext

    var body: some View {
        HStack(spacing: 12) {
            Text(skill.name ?? "Unknown Skill")
                .font(.subheadline)
                .frame(width: 160, alignment: .leading)
                .lineLimit(1)
                .truncationMode(.tail)

            ForEach(groups, id: \.objectID) { group in
                StuntAssignmentToggle(
                    skill: skill,
                    group: group,
                    skillViewModel: skillViewModel,
                    viewContext: viewContext
                )
            }
        }
    }
}

private struct StuntAssignmentToggle: View {
    @ObservedObject var skill: Skill
    @ObservedObject var group: StuntGroup
    let skillViewModel: SkillViewModel
    let viewContext: NSManagedObjectContext

    private var isAssigned: Bool {
        guard let stuntGroups = skill.stuntGroups as? Set<StuntGroup> else { return false }
        return stuntGroups.contains { $0.objectID == group.objectID }
    }

    var body: some View {
        Button(action: toggleAssignment) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isAssigned ? Color.accentColor : Color.gray.opacity(0.4), lineWidth: 1)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(isAssigned ? Color.accentColor : Color.clear)
                    )
                    .frame(width: 44, height: 44)

                if isAssigned {
                    Image(systemName: "checkmark")
                        .foregroundColor(.white)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(group.name ?? "Group") assigned to \(skill.name ?? "Skill")")
        .accessibilityValue(isAssigned ? "Assigned" : "Not Assigned")
    }

    private func toggleAssignment() {
        if isAssigned {
            skillViewModel.unassignStuntGroup(group, from: skill, context: viewContext)
        } else {
            skillViewModel.assignStuntGroup(group, to: skill, context: viewContext)
        }
    }
}
