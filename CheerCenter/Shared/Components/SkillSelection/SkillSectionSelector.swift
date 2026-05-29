//
//  SkillSectionSelector.swift
//  CheerCenter
//
//  Created by Jules on 10/25/24.
//

import CoreData
import SwiftUI
import UIKit

/// Section header and expandable list of skills for selection.
/// Supports both simple (Run-Thru) and detailed (Practice Session) selection modes.
struct SkillSectionSelector: View {

    let section: String
    let skills: [Skill]
    @Binding var selectedSkills: Set<Skill>
    var excludedSkills: Set<Skill> = [] // Optional for Run-Thru
    var showBulkSelection: Bool = true // Hide for single selection mode
    let isExpanded: Bool
    var selectionMode: SelectionMode = .multi

    // Optional bindings for detailed mode (Add Practice Session)
    var expandedSkills: Binding<Set<Skill>>? // For skill expansion
    var expandedStuntGroups: Binding<Set<StuntGroup>>? // For stunt group expansion
    var attemptedStuntGroups: Binding<[Skill: Set<StuntGroup>]>? // For partial selection

    let onToggleSection: () -> Void
    let onToggleSkill: (Skill) -> Void
    let onToggleExpanded: () -> Void

    private var totalCount: Int {
        skills.count
    }

    private var selectionStats: (selectedCount: Int, excludedCount: Int, allSelected: Bool) {
        var selected = 0
        var excluded = 0
        var all = true

        for skill in skills {
            let isSelected = selectedSkills.contains(skill)
            let isExcluded = excludedSkills.contains(skill)

            if isSelected && !isExcluded {
                selected += 1
            }
            if isExcluded {
                excluded += 1
            }
            if !isSelected {
                all = false
            }
        }

        return (selected, excluded, all)
    }

    var body: some View {
        let stats = selectionStats
        let selectedCount = stats.selectedCount
        let excludedCount = stats.excludedCount
        let allSelected = stats.allSelected

        return VStack(spacing: 0) {
            // Section Header
            HStack(spacing: 0) {
                // Expansion Toggle
                Button(action: onToggleExpanded) {
                    HStack {
                        Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                            .accessibilityHidden(true)
                            .font(.subheadline)
                            .foregroundColor(.secondary)

                        Text(section)
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(.primary)

                        Spacer()
                    }
                    .padding(.vertical, AppConfiguration.UI.smallPadding)
                    .padding(.leading, 12)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel("\(section), \(isExpanded ? "expanded" : "collapsed")")
                .accessibilityHint("Toggles section visibility")

                // Selection Toggle
                if showBulkSelection {
                    Button(action: {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        onToggleSection()
                    }) {
                        HStack(spacing: 6) {
                            if !allSelected {
                                Text("Select All")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                    .foregroundColor(AppConfiguration.Colors.primary)
                            }

                            Text("\(selectedCount)/\(totalCount)")
                                .font(.subheadline)
                                .foregroundColor(.secondary)

                            if excludedCount > 0 {
                                Text("(\(excludedCount) out)")
                                    .font(.caption2)
                                    .foregroundColor(AppConfiguration.Colors.warning)
                            }

                            Image(systemName: allSelected ? "checkmark.circle.fill" : "circle")
                                .accessibilityHidden(true)
                                .foregroundColor(allSelected ? AppConfiguration.Colors.primary : AppConfiguration.Colors.secondaryText)
                                .font(.body)
                        }
                        .padding(.vertical, AppConfiguration.UI.smallPadding)
                        .padding(.trailing, 12)
                        .padding(.leading, 8)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .padding(.trailing, 8)
                    .accessibilityAddTraits(allSelected ? [.isButton, .isSelected] : [.isButton])
                    .accessibilityLabel(allSelected ? "Deselect all skills in \(section)" : "Select all skills in \(section)")
                    .accessibilityValue("\(selectedCount) of \(totalCount) selected")
                }
            }
            .background(AppConfiguration.Colors.secondaryBackground)
            .cornerRadius(AppConfiguration.UI.smallCornerRadius)

            // Expanded Skill List
            if isExpanded {
                VStack(spacing: 4) {
                    ForEach(skills, id: \.objectID) { skill in
                        // Create binding for this specific skill's stunt groups
                        let skillStuntGroupsBinding = attemptedStuntGroups.map { binding in
                            Binding<Set<StuntGroup>>(
                                get: { binding.wrappedValue[skill] ?? [] },
                                set: { newSet in
                                    if newSet.isEmpty {
                                        binding.wrappedValue.removeValue(forKey: skill)
                                    } else {
                                        binding.wrappedValue[skill] = newSet
                                    }
                                }
                            )
                        }

                        UnifiedSelectableSkillRow(
                            skill: skill,
                            isSelected: selectedSkills.contains(skill),
                            isExcluded: excludedSkills.contains(skill),
                            isExpanded: expandedSkills?.wrappedValue.contains(skill) ?? false,
                            expandedStuntGroups: expandedStuntGroups,
                            attemptedStuntGroups: skillStuntGroupsBinding,
                            onToggleSelection: { onToggleSkill(skill) },
                            onToggleExpansion: {
                                if let expandedSkillsBinding = expandedSkills {
                                    if expandedSkillsBinding.wrappedValue.contains(skill) {
                                        expandedSkillsBinding.wrappedValue.remove(skill)
                                    } else {
                                        expandedSkillsBinding.wrappedValue.insert(skill)
                                    }
                                }
                            }
                        )
                        .padding(.leading, 12) // Indent skills slightly

                        if skill != skills.last {
                             Divider().padding(.leading, 20)
                        }
                    }
                }
                .padding(.top, 8)
                .padding(.bottom, 8)
            }
        }
    }
}
