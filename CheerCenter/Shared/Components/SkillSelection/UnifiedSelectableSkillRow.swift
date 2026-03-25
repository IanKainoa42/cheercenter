//
//  UnifiedSelectableSkillRow.swift
//  CheerCenter
//
//  Created by Jules on 10/25/24.
//

import CheerRulesKit
import CoreData
import SwiftUI

/// Unified row for displaying and selecting a skill.
/// Supports both simple selection (Run-Thru) and detailed expansion (Practice Session).
/// Refactored to use StandardSkillRow.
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

    // Width of the expansion indicator (24) + spacing (12) in StandardSkillRow
    private let expansionIndent: CGFloat = 36

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Main Skill Row
            HStack(spacing: 0) {
                // Indentation for items without children in detailed mode
                if expandedStuntGroups != nil && !canExpand {
                    Spacer().frame(width: expansionIndent)
                }

                StandardSkillRow(
                    skill: skill,
                    isSelected: isSelected,
                    selectionMode: .multi,
                    isExpanded: isExpanded,
                    showExpansionIndicator: canExpand && onToggleExpansion != nil,
                    isExcluded: isExcluded,
                    showDifficulty: false, // Simple display for selection lists
                    onToggleSelection: onToggleSelection,
                    onToggleExpansion: onToggleExpansion
                )
            }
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
                        .padding(.leading, 28) // Alignment for children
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
