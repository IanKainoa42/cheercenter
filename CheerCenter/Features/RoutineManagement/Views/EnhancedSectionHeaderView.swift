import SwiftUI

struct EnhancedSectionHeaderView: View {
    let sectionNumber: Int16
    var sectionName: String? = nil
    let skills: [Skill]
    let skillViewModel: SkillViewModel
    let onAddSkill: () -> Void

    private var assignedSkillsCount: Int {
        var count = 0
        for skill in skills where !((skill.athletes?.allObjects.isEmpty) ?? true) {
            count += 1
        }
        return count
    }

    private var skillInstancesCount: Int {
        skillViewModel.getTotalSkillInstances(for: skills)
    }

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(sectionName ?? "Section \(sectionNumber)")
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                    .accessibilityAddTraits(.isHeader)

                Text(
                    "\(assignedSkillsCount)/\(skills.count) assigned • \(skillInstancesCount) attempts"
                )
                .font(.caption)
                .foregroundColor(.secondary)
                .accessibilityLabel("\(assignedSkillsCount) of \(skills.count) assigned, \(skillInstancesCount) attempts")
            }

            Spacer()

            // Add Skill button
            Button(action: onAddSkill) {
                HStack(spacing: 4) {
                    Image(systemName: "plus.circle.fill")
                        .font(.caption)
                    Text("Add Skill")
                        .font(.caption)
                        .fontWeight(.medium)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(AppConfiguration.Colors.primary.opacity(0.1))
                .foregroundColor(AppConfiguration.Colors.primary)
                .cornerRadius(AppConfiguration.UI.smallCornerRadius)
            }
            .buttonStyle(.plain)

            // Section completion indicator
            HStack(spacing: 8) {
                if assignedSkillsCount == skills.count && !skills.isEmpty {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                        .font(.caption)
                } else if !skills.isEmpty {
                    // Show assignment progress
                    Text("\(assignedSkillsCount)/\(skills.count)")
                        .font(.caption2)
                        .fontWeight(.medium)
                        .foregroundColor(.orange)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.orange.opacity(0.1))
                        .cornerRadius(AppConfiguration.UI.smallCornerRadius)
                }
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 4)
    }
}
