//
//  SectionsSidebarView+ListRow.swift
//  CheerCenter
//
//  Extracted row view for SectionsSidebarView
//

import SwiftUI
import CoreData

struct SectionRowView: View {
    let sectionNumber: Int16
    let skills: [Skill]
    let isSelected: Bool
    let onTap: () -> Void
    let onDelete: () -> Void

    private var assignedSkillsCount: Int {
        skills.filter { !($0.athletes?.allObjects.isEmpty ?? true) }.count
    }

    private var skillInstancesCount: Int {
        // Calculate total skill instances across all skills in this section
        skills.reduce(0) { total, skill in
            if skillViewModel.isStuntSkill(skill.name ?? "") || skillViewModel.isTossSkill(skill.name ?? "") {
                // For stunt/toss skills: count stunt groups
                if skill.attemptCount > 1 {
                    return total + skillViewModel.getAssignedAttemptsCount(skill)
                } else {
                    return total + (skill.stuntGroups?.count ?? 0)
                }
            } else {
                // For individual skills: count athletes
                return total + (skill.athletes?.count ?? 0)
            }
        }
    }

    @EnvironmentObject private var skillViewModel: SkillViewModel

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                // Section number indicator
                VStack {
                    Text("\(sectionNumber)")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(isSelected ? .white : .accentColor)
                }
                .frame(width: 32, height: 32)
                .background(
                    Circle()
                        .fill(isSelected ? Color.accentColor : Color.accentColor.opacity(0.1))
                )

                // Section info
                VStack(alignment: .leading, spacing: 4) {
                    Text("Section \(sectionNumber)")
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(isSelected ? .white : .primary)

                    HStack(spacing: 8) {
                        Label("\(skills.count)", systemImage: "star.fill")
                            .font(.caption)
                            .foregroundColor(isSelected ? .white.opacity(0.8) : .secondary)

                        Label("\(assignedSkillsCount)", systemImage: "person.fill")
                            .font(.caption)
                            .foregroundColor(
                                assignedSkillsCount == skills.count && skills.count > 0
                                    ? (isSelected ? .green : .green)
                                    : (isSelected ? .orange : .orange)
                            )

                        if skillInstancesCount > 0 {
                            Label("\(skillInstancesCount)", systemImage: "person.2.fill")
                                .font(.caption)
                                .foregroundColor(isSelected ? .white.opacity(0.8) : .blue)
                        }
                    }
                }

                Spacer()

                // Delete button
                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .font(.caption)
                        .foregroundColor(.red)
                        .accessibilityLabel("Delete Section")
                }
                .buttonStyle(.plain)
                .opacity(isSelected ? 0.7 : 1.0)
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 12)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? Color.accentColor : Color.clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.accentColor : Color.secondary.opacity(0.2), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Preview

struct SectionRowView_Previews: PreviewProvider {
    static var previews: some View {
        let context = PersistenceController.preview.container.viewContext

        // Create a few sample skills in-memory
        let skill1 = Skill(context: context)
        skill1.id = UUID()
        skill1.name = "Lib"
        skill1.sectionOrder = 1

        let skill2 = Skill(context: context)
        skill2.id = UUID()
        skill2.name = "Back Handspring"
        skill2.sectionOrder = 1

        return SectionRowView(
            sectionNumber: 1,
            skills: [skill1, skill2],
            isSelected: false,
            onTap: {},
            onDelete: {}
        )
        .environmentObject(AppStateManager.shared.skillViewModel)
        .previewLayout(.sizeThatFits)
        .padding()
    }
}
