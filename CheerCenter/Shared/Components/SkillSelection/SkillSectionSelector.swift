//
//  SkillSectionSelector.swift
//  CheerCenter
//
//  Created by Jules on 10/25/24.
//

import CoreData
import SwiftUI

/// Section header and expandable list of skills for selection.
/// Supports both simple (Run-Thru) and detailed (Practice Session) selection modes.
struct SkillSectionSelector: View {
    let section: String
    let skills: [Skill]
    @Binding var selectedSkills: Set<Skill>
    var excludedSkills: Set<Skill> = [] // Optional for Run-Thru
    let isExpanded: Bool

    // Optional bindings for detailed mode (Add Practice Session)
    var expandedSkills: Binding<Set<Skill>>? // For skill expansion
    var expandedStuntGroups: Binding<Set<StuntGroup>>? // For stunt group expansion
    var attemptedStuntGroups: Binding<[Skill: Set<StuntGroup>]>? // For partial selection

    let onToggleSection: () -> Void
    let onToggleSkill: (Skill) -> Void
    let onToggleExpanded: () -> Void

    private var selectedCount: Int {
        skills.filter { selectedSkills.contains($0) && !excludedSkills.contains($0) }.count
    }

    private var totalCount: Int {
        skills.count
    }

    private var excludedCount: Int {
        skills.filter { excludedSkills.contains($0) }.count
    }

    private var allSelected: Bool {
        skills.allSatisfy { selectedSkills.contains($0) }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Section Header
            HStack(spacing: 0) {
                // Expand Button
                Button(action: onToggleExpanded) {
                    HStack {
                        Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        Text(section)
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(.primary)

                        Spacer()

                        HStack(spacing: 4) {
                            Text("\(selectedCount)/\(totalCount)")
                                .font(.caption)
                                .foregroundColor(.secondary)

                            if excludedCount > 0 {
                                Text("(\(excludedCount) out)")
                                    .font(.caption2)
                                    .foregroundColor(.orange)
                            }
                        }
                    }
                    .padding(.vertical, 10)
                    .padding(.leading, 12)
                    .contentShape(Rectangle()) // Make entire area tappable
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(section), \(isExpanded ? "Expanded" : "Collapsed"), \(selectedCount) of \(totalCount) selected")
                .accessibilityHint("Double tap to toggle visibility.")

                // Select All Button
                Button(action: onToggleSection) {
                    Image(systemName: allSelected ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundColor(allSelected ? .blue : .secondary)
                        .padding(10) // Large touch target
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(allSelected ? "Deselect all skills in \(section)" : "Select all skills in \(section)")
                .accessibilityHint("Double tap to toggle selection for all skills in this section.")
            }
            .background(Color(.systemGray6))
            .cornerRadius(8)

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
