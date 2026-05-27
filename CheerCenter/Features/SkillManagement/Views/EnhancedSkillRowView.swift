//
//  EnhancedSkillRowView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import SwiftUI
import UIKit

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
        Group {
            if isMultiSelectMode {
                Button(action: {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    onToggleSelection()
                }) {
                    rowContent
                }
                .buttonStyle(.plain)
            } else {
                rowContent
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(skill.name ?? "Unnamed Skill"), \(isSelected ? "selected" : "not selected")")
        .accessibilityHint(isMultiSelectMode ? "Toggles selection" : "")
        .accessibilityAddTraits(isSelected && isMultiSelectMode ? [.isButton, .isSelected] : [.isButton])
    }

    private var rowContent: some View {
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
    }

    private var selectionIndicator: some View {
        Group {
            if isMultiSelectMode {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundColor(isSelected ? AppConfiguration.Colors.primary : AppConfiguration.Colors.secondaryText)
                    .frame(minWidth: 44, minHeight: 44)
                    .accessibilityHidden(true)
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
        return skill.derivedCategoryType?.displayName ?? skill.category?.name
    }

    private var trailingActions: some View {
        HStack(spacing: 8) {
            Button(
                action: onAssignAthletes
            ) {
                let isStunt = skillViewModel.isStuntOrTossSkill(skill)
                HStack(spacing: 4) {
                    Image(systemName: isStunt ? "person.3.fill" : "person.fill")
                        .font(.caption)
                    Text(isStunt ? "Assign Groups" : "Assign Athletes")
                        .font(.caption)
                        .fontWeight(.medium)
                }
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .foregroundColor(AppConfiguration.Colors.primary)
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
