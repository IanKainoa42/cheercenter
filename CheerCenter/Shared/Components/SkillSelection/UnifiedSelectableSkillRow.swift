//
//  UnifiedSelectableSkillRow.swift
//  CheerCenter
//
//  Created by Jules on 10/25/24.
//

import CoreData
import SwiftUI

/// Unified row for displaying and selecting a skill.
/// Supports both simple selection (Run-Thru) and detailed expansion (Practice Session).
struct UnifiedSelectableSkillRow: View {
    let skill: Skill
    let isSelected: Bool
    var isExcluded: Bool = false
    var isExpanded: Bool = false

    // Optional bindings for detailed stunt group selection.
    // If these are provided, the row supports expansion.
    var expandedStuntGroups: Binding<Set<StuntGroup>>?
    var attemptedStuntGroups: Binding<Set<StuntGroup>>?

    let onToggleSelection: () -> Void
    var onToggleExpansion: (() -> Void)? = nil

    private var skillType: SkillType {
        SkillType.type(for: skill)
    }

    private var stuntGroups: [StuntGroup] {
        guard let groupsSet = skill.stuntGroups as? Set<StuntGroup> else { return [] }
        return Array(groupsSet).sorted { ($0.name ?? "") < ($1.name ?? "") }
    }

    private var athletes: [Athlete] {
        guard let athletesSet = skill.athletes as? Set<Athlete> else { return [] }
        return Array(athletesSet).sorted {
            AthleteNameFormatter.fullName(for: $0) < AthleteNameFormatter.fullName(for: $1)
        }
    }

    private var hasChildren: Bool {
        if skillType == .stunting {
            return !stuntGroups.isEmpty
        } else {
            return !athletes.isEmpty
        }
    }

    private var canExpand: Bool {
        expandedStuntGroups != nil && hasChildren
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Main Skill Row
            HStack(spacing: 8) {
                // Expansion Chevron (only if detailed mode and has children)
                if let onToggleExpansion = onToggleExpansion, canExpand {
                    Button(action: onToggleExpansion) {
                        Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PlainButtonStyle())
                } else if expandedStuntGroups != nil {
                     // Spacer to align with expanded rows even if no children
                    Spacer().frame(width: 44)
                }

                // Skill Name (with strikethrough if excluded)
                Button(action: onToggleSelection) {
                    HStack {
                        Text(skill.name ?? "Unknown")
                            .font(.subheadline)
                            .foregroundColor(isExcluded ? .secondary : .primary)
                            .strikethrough(isExcluded)

                        Spacer()

                        // Status Indicator
                        if isExcluded {
                            Text("Athlete out")
                                .font(.caption2)
                                .foregroundColor(AppConfiguration.Colors.warning)
                        } else {
                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .foregroundColor(isSelected ? AppConfiguration.Colors.primary : AppConfiguration.Colors.secondaryText)
                                .font(.body) // Ensure consistent size
                        }
                    }
                }
                .buttonStyle(PlainButtonStyle())
                .disabled(isExcluded)

                // If in detailed mode, we might want a specific selection button separate from the name?
                // The legacy ExpandableSkillRowView had a separate button.
                // The legacy SkillSelectionRow had the whole row as a button.
                // Here, I'm making the name + status clickable for selection.
            }
            .padding(.vertical, 6)
            .padding(.horizontal, 4)
            .background(isExcluded ? AppConfiguration.Colors.warning.opacity(0.1) : Color.clear)
            .cornerRadius(AppConfiguration.UI.smallCornerRadius)

            // Expanded Content (Detailed Mode)
            if isExpanded, let expandedStuntGroupsBinding = expandedStuntGroups, let attemptedStuntGroupsBinding = attemptedStuntGroups {
                if skillType == .stunting {
                    // Show stunt groups
                    ForEach(stuntGroups, id: \.objectID) { group in
                        ExpandableStuntGroupRowView(
                            stuntGroup: group,
                            isExpanded: expandedStuntGroupsBinding.wrappedValue.contains(group),
                            isSelected: isSelected && attemptedStuntGroupsBinding.wrappedValue.contains(group),
                            onToggleExpansion: {
                                if expandedStuntGroupsBinding.wrappedValue.contains(group) {
                                    expandedStuntGroupsBinding.wrappedValue.remove(group)
                                } else {
                                    expandedStuntGroupsBinding.wrappedValue.insert(group)
                                }
                            },
                            onToggleSelection: {
                                if attemptedStuntGroupsBinding.wrappedValue.contains(group) {
                                    attemptedStuntGroupsBinding.wrappedValue.remove(group)
                                } else {
                                    attemptedStuntGroupsBinding.wrappedValue.insert(group)
                                    // Ensure skill is selected if a group is selected
                                    if !isSelected {
                                        onToggleSelection()
                                    }
                                }
                            }
                        )
                        .padding(.leading, 28)
                    }
                } else {
                    // Show athletes directly
                    ForEach(athletes, id: \.objectID) { athlete in
                        SkillAthleteRowView(athlete: athlete)
                            .padding(.leading, 28)
                    }
                }
            }
        }
    }
}
