//
//  EnhancedSkillRowView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import SwiftUI

struct EnhancedSkillRowView: View {
    let skill: Skill
    let isMultiSelectMode: Bool
    let isSelected: Bool
    let onEdit: () -> Void
    let onAssignAthletes: () -> Void
    let onToggleSelection: () -> Void
    @EnvironmentObject var skillViewModel: SkillViewModel

    private var rowViewModel: SkillRowViewModel {
        SkillRowViewModel(skillViewModel: skillViewModel)
    }

    private var isAssigned: Bool {
        rowViewModel.isAssigned(skill)
    }

    private var skillInstanceCount: Int {
        rowViewModel.getSkillInstanceCount(skill)
    }

    var body: some View {
        HStack(spacing: 12) {
            selectionIndicator
            skillIcon
            detailsSection
            Spacer()
            if !isMultiSelectMode { trailingActions }
        }
        .padding(.vertical, AppConfiguration.UI.smallPadding)
        .padding(.horizontal, 4)
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                .fill(isSelected ? AppConfiguration.Colors.primary.opacity(0.1) : Color.clear)
        )
        .contentShape(Rectangle())
        .accessibilityLabel("\(skill.name ?? "Unnamed Skill"), \(isSelected ? "selected" : "not selected")")
        .accessibilityHint(isMultiSelectMode ? "Double-tap to toggle selection" : "")
        // Tap gesture only active in multi-select mode to avoid conflicts with button actions
        .accessibilityAddTraits(.isButton)
        .onTapGesture {
            if isMultiSelectMode {
                onToggleSelection()
            }
        }
    }

    private var selectionIndicator: some View {
        Group {
            if isMultiSelectMode {
                Button(action: onToggleSelection) {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundColor(isSelected ? AppConfiguration.Colors.primary : AppConfiguration.Colors.secondaryText)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isSelected ? "Deselect \(skill.name ?? "Skill")" : "Select \(skill.name ?? "Skill")")
            }
        }
    }

    private var skillIcon: some View {
        Image(systemName: isAssigned ? "person.circle.fill" : "person.circle")
            .font(.title2)
            .foregroundColor(isAssigned ? AppConfiguration.Colors.success : AppConfiguration.Colors.secondaryText)
    }

    private var detailsSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center, spacing: 8) {
                Text(skill.name ?? "Unnamed Skill")
                    .font(.headline)
                    .foregroundColor(AppConfiguration.Colors.text)

                if let type = skillType {
                    SkillTypeBadge(type: type)
                }
            }

            HStack(spacing: 8) {
                DifficultyBadge(difficulty: skill.difficulty ?? "Unknown")

                HStack(spacing: 4) {
                    Image(
                        systemName: isAssigned ? "checkmark.circle.fill" : "exclamationmark.circle"
                    )
                    .font(.caption2)
                    .foregroundColor(isAssigned ? AppConfiguration.Colors.success : AppConfiguration.Colors.warning)
                    Text(assignmentText)
                        .font(.caption)
                        .foregroundColor(isAssigned ? AppConfiguration.Colors.success : AppConfiguration.Colors.warning)
                }
            }
        }
    }

    private var skillType: String? {
        if let categoryName = skill.category?.name {
            return categoryName
        }

        // Fallback to section name if recognizable
        if let sectionName = skill.sectionName {
            let lowerSection = sectionName.lowercased()
            if lowerSection.contains("stunt") { return "Stunts" }
            if lowerSection.contains("pyramid") { return "Pyramid" }
            if lowerSection.contains("toss") { return "Tosses" }
            if lowerSection.contains("jump") { return "Jumps" }
            if lowerSection.contains("standing") { return "Standing Tumbling" }
            if lowerSection.contains("running") { return "Running Tumbling" }
            if lowerSection.contains("tumbling") { return "Tumbling" }
        }

        return nil
    }

    private var trailingActions: some View {
        HStack(spacing: 8) {
            if skillViewModel.isStuntOrTossSkill(skill) {
                Button(
                    action: onAssignAthletes
                ) {
                    HStack(spacing: 4) {
                        Image(systemName: "person.3.fill")
                            .font(.caption)
                        Text("Groups")
                            .font(.caption)
                            .fontWeight(.medium)
                    }
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .foregroundColor(AppConfiguration.Colors.primary)
            }
            Button(
                action: onEdit
            ) {
                Image(systemName: "pencil")
                    .font(.caption)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .accessibilityLabel("Edit \(skill.name ?? "skill")")
        }
    }

    private var assignmentText: String {
        rowViewModel.getAssignmentText(skill)
    }
}
