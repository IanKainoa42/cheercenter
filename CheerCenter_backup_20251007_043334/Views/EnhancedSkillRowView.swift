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
        if skillViewModel.isStuntSkill(skill.name ?? "") || skillViewModel.isTossSkill(skill.name ?? "") {
            // For multi-attempt skills, check if all attempts are assigned
            if skill.attemptCount > 1 {
                return skillViewModel.getAssignedAttemptsCount(skill) == skill.attemptCount
            } else {
                return !(skill.stuntGroups?.allObjects.isEmpty ?? true)
            }
        } else {
            // For individual skills (tumbling, jumps), check athlete assignments
            return !(skill.athletes?.allObjects.isEmpty ?? true)
        }
    }
    
    private var skillInstanceCount: Int {
        // Check if this is a stunt/toss skill (uses stunt group assignment)
        if skillViewModel.isStuntSkill(skill.name ?? "") || skillViewModel.isTossSkill(skill.name ?? "") {
            // For multi-attempt skills, count stunt group instances across all attempts
            if skill.attemptCount > 1 {
                let attempts = skillViewModel.getSkillAttempts(skill)
                return attempts
                    .compactMap { attempt in
                        attempt.stuntGroup != nil ? 1 : 0
                    }
                    .reduce(0, +)
            } else {
                // For stunt groups: 1 stunt group = 1 skill instance (regardless of group size)
                if let stuntGroups = skill.stuntGroups as? Set<StuntGroup> {
                    return stuntGroups.count
                }
                return 0
            }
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
        .padding(.vertical, 8)
        .padding(.horizontal, 4)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(isSelected ? Color.blue.opacity(0.1) : Color.clear)
        )
        .contentShape(Rectangle())
        .onTapGesture {
            if isMultiSelectMode {
                onToggleSelection()
            }
        }
    }

    private var selectionIndicator: some View {
        Group {
            if isMultiSelectMode {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundColor(isSelected ? .blue : .gray)
                    .onTapGesture { onToggleSelection() }
            }
        }
    }

    private var skillIcon: some View {
        Image(systemName: isAssigned ? "person.circle.fill" : "person.circle")
            .font(.title2)
            .foregroundColor(isAssigned ? .green : .gray)
    }

    private var detailsSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(skill.name ?? "Unnamed Skill")
                .font(.headline)
                .foregroundColor(.primary)
            HStack(spacing: 8) {
                Text(skill.difficulty ?? "Unknown")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(difficultyColor(skill.difficulty ?? ""))
                    .cornerRadius(6)
                HStack(spacing: 4) {
                    Image(systemName: isAssigned ? "checkmark.circle.fill" : "exclamationmark.circle")
                        .font(.caption2)
                        .foregroundColor(isAssigned ? .green : .orange)
                    Text(assignmentText)
                        .font(.caption)
                        .foregroundColor(isAssigned ? .green : .orange)
                }
            }
        }
    }

    private var trailingActions: some View {
        HStack(spacing: 8) {
            if skillViewModel.isStuntSkill(skill.name ?? "") || skillViewModel.isTossSkill(skill.name ?? "") {
                Button(
                    action: onAssignAthletes,
                    label: {
                        HStack(spacing: 4) {
                            Image(systemName: "person.3.fill")
                                .font(.caption)
                            Text("Groups")
                                .font(.caption)
                                .fontWeight(.medium)
                        }
                    }
                )
                .buttonStyle(.bordered)
                .controlSize(.small)
                .foregroundColor(.blue)
            }
            Button(
                action: onEdit,
                label: {
                    Image(systemName: "pencil")
                        .font(.caption)
                }
            )
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
    }
    
    private var assignmentText: String {
        // Check if this is a stunt/toss skill (uses stunt group assignment)
        if skillViewModel.isStuntSkill(skill.name ?? "") || skillViewModel.isTossSkill(skill.name ?? "") {
            // For multi-attempt skills, show attempt assignment status
            if skill.attemptCount > 1 {
                let assignedAttempts = skillViewModel.getAssignedAttemptsCount(skill)
                if assignedAttempts == 0 {
                    return "\(skill.attemptCount) attempts - none assigned"
                } else if assignedAttempts == skill.attemptCount {
                    return "\(skill.attemptCount) attempts - all assigned"
                } else {
                    return "\(skill.attemptCount) attempts - \(assignedAttempts) assigned"
                }
            } else {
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
    
    private func difficultyColor(_ difficulty: String) -> Color {
        switch difficulty {
        case "Level Appropriate":
            return .blue
        case "Advanced Level Appropriate":
            return .orange
        case "Elite Level Appropriate":
            return .red
        case "Beginner":
            return .green
        case "Intermediate":
            return .yellow
        case "Advanced":
            return .orange
        case "Elite":
            return .red
        default:
            return .gray
        }
    }
}
