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

    private var isAssigned: Bool {
        // Check if this is a stunt/toss skill (uses stunt group assignment)
        if skillViewModel.isStuntSkill(skill.name ?? "")
            || skillViewModel.isTossSkill(skill.name ?? "") {
            return !(skill.stuntGroups?.allObjects.isEmpty ?? true)
        } else {
            // For individual skills (tumbling, jumps), check athlete assignments
            return (skill.athletes?.count ?? 0) > 0
        }
    }

    private var skillInstanceCount: Int {
        // Check if this is a stunt/toss skill (uses stunt group assignment)
        if skillViewModel.isStuntSkill(skill.name ?? "")
            || skillViewModel.isTossSkill(skill.name ?? "") {
            // For stunt groups: 1 stunt group = 1 skill instance (regardless of group size)
            return skill.stuntGroups?.count ?? 0
        } else {
            // For individual skills (tumbling, jumps): 1 athlete = 1 skill instance
            return skill.athletes?.count ?? 0
        }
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
            if skillViewModel.isStuntSkill(skill.name ?? "")
                || skillViewModel.isTossSkill(skill.name ?? "") {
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
        // Check if this is a stunt/toss skill (uses stunt group assignment)
        if skillViewModel.isStuntSkill(skill.name ?? "")
            || skillViewModel.isTossSkill(skill.name ?? "") {
            // Single attempt stunt skill
            if let stuntGroups = skill.stuntGroups as? Set<StuntGroup>, !stuntGroups.isEmpty {
                let groupNames = stuntGroups.compactMap { $0.name }.joined(separator: ", ")
                let totalMembers = stuntGroups.reduce(0) { total, group in
                    var memberCount = 0
                    if group.flyer != nil { memberCount += 1 }
                    if group.spotter != nil { memberCount += 1 }
                    if group.mainBase != nil { memberCount += 1 }
                    if group.sideBase != nil { memberCount += 1 }
                    if group.frontSpot != nil { memberCount += 1 }
                    return total + memberCount
                }
                if totalMembers == 0 {
                    return "\(groupNames) (no members)"
                } else if totalMembers == 1 {
                    return "\(groupNames) (1 member)"
                } else {
                    return "\(groupNames) (\(totalMembers) members)"
                }
            } else {
                return "No stunt groups assigned"
            }
        } else {
            // For individual skills (tumbling, jumps)
            if skillInstanceCount == 0 {
                return "Unassigned"
            } else if skillInstanceCount == 1 {
                return "1 athlete"
            } else {
                return "\(skillInstanceCount) athletes"
            }
        }
    }
}
