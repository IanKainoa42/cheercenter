//
//  SkillTreeView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/9/26.
//

import CoreData
import SwiftUI

/// Hierarchical tree view of skills organized by section
struct SkillTreeView: View {
    let allSkills: [Skill]
    @Binding var selectedSkills: Set<Skill>
    @Binding var attemptedStuntGroups: [Skill: Set<StuntGroup>]
    let attendanceStatuses: [Athlete: AttendanceStatus]

    @State private var expandedSections: Set<String> = []
    @State private var expandedSkills: Set<Skill> = []
    @State private var expandedStuntGroups: Set<StuntGroup> = []

    private var groupedSkills: [(name: String, skills: [Skill])] {
        let grouped = Dictionary(grouping: allSkills) { $0.sectionName ?? "Unassigned" }
        return grouped.map { key, value in
            (name: key, skills: value.sorted { ($0.name ?? "") < ($1.name ?? "") })
        }.sorted { $0.name < $1.name }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(groupedSkills, id: \.name) { group in
                VStack(alignment: .leading, spacing: 0) {
                    // Section Header
                    HStack {
                        Button(action: { toggleSectionExpansion(group.name) }) {
                            HStack(spacing: 4) {
                                Image(
                                    systemName: expandedSections.contains(group.name)
                                        ? "chevron.down" : "chevron.right"
                                )
                                .font(.caption)
                                .foregroundColor(.secondary)
                                Text(group.name)
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .buttonStyle(PlainButtonStyle())

                        Spacer()

                        Button(action: { toggleSection(group.skills) }) {
                            Text(isSectionSelected(group.skills) ? "Deselect" : "Select")
                                .font(.caption)
                                .fontWeight(.medium)
                                .foregroundColor(.blue)
                        }
                    }
                    .padding(.vertical, 8)
                    .padding(.horizontal, 4)
                    .background(Color.gray.opacity(0.1))

                    // Skills in Section (only show if expanded)
                    if expandedSections.contains(group.name) {
                        ForEach(group.skills, id: \.objectID) { skill in
                            ExpandableSkillRowView(
                                skill: skill,
                                isSelected: selectedSkills.contains(skill),
                                isExpanded: expandedSkills.contains(skill),
                                expandedStuntGroups: $expandedStuntGroups,
                                attemptedStuntGroups: Binding(
                                    get: { attemptedStuntGroups[skill] ?? [] },
                                    set: { newSet in
                                        if newSet.isEmpty {
                                            attemptedStuntGroups.removeValue(forKey: skill)
                                        } else {
                                            attemptedStuntGroups[skill] = newSet
                                        }
                                    }
                                ),
                                attendanceStatuses: attendanceStatuses,
                                onToggleSelection: { toggleSelection(for: skill) },
                                onToggleExpansion: { toggleSkillExpansion(skill) }
                            )

                            Divider()
                        }
                    }
                }
            }
        }
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
        )
    }

    private func toggleSelection(for skill: Skill) {
        if selectedSkills.contains(skill) {
            selectedSkills.remove(skill)
        } else {
            selectedSkills.insert(skill)
        }
    }

    private func toggleSection(_ skills: [Skill]) {
        let allSelected = skills.allSatisfy { selectedSkills.contains($0) }
        if allSelected {
            for skill in skills {
                selectedSkills.remove(skill)
            }
        } else {
            for skill in skills {
                selectedSkills.insert(skill)
            }
        }
    }

    private func isSectionSelected(_ skills: [Skill]) -> Bool {
        skills.allSatisfy { selectedSkills.contains($0) }
    }

    private func toggleSectionExpansion(_ sectionName: String) {
        if expandedSections.contains(sectionName) {
            expandedSections.remove(sectionName)
        } else {
            expandedSections.insert(sectionName)
        }
    }

    private func toggleSkillExpansion(_ skill: Skill) {
        if expandedSkills.contains(skill) {
            expandedSkills.remove(skill)
        } else {
            expandedSkills.insert(skill)
        }
    }
}
