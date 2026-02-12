//
//  AddPracticeSessionView+SkillsAttempted.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/21/24.
//

import CoreData
import SwiftUI

/// Main container view for the skills attempted section
/// Extracted components are in AddPracticeSessionView+SkillsAttempted/ directory
struct AddPracticeSessionViewSkillsAttempted: View {
    let allSkills: [Skill]
    @Binding var selectedSkills: Set<Skill>
    @Binding var attemptedStuntGroups: [Skill: Set<StuntGroup>]
    let attendanceStatuses: [Athlete: AttendanceStatus]

    @State private var isExpanded = false
    @State private var expandedSections: Set<String> = []

    private var groupedSkills: [(name: String, skills: [Skill])] {
        let grouped = Dictionary(grouping: allSkills) { $0.sectionName ?? "Unassigned" }
        return grouped.map { key, value in
            (name: key, skills: value.sorted { ($0.name ?? "") < ($1.name ?? "") })
        }.sorted { $0.name < $1.name }
    }

    // State for detailed expansion (lifted from SkillTreeView)
    @State private var expandedSections: Set<String> = []
    @State private var expandedSkills: Set<Skill> = []
    @State private var expandedStuntGroups: Set<StuntGroup> = []

    private var selectedCount: Int {
        selectedSkills.count
    }

    private var stuntingSkills: [Skill] {
        allSkills.filter { SkillType.type(for: $0) == .stunting }
    }

    private var tumblingSkills: [Skill] {
        allSkills.filter { SkillType.type(for: $0) == .tumbling }
    }

    private var jumpingSkills: [Skill] {
        allSkills.filter { SkillType.type(for: $0) == .jumping }
    }

    private var groupedSkills: [(name: String, skills: [Skill])] {
        let grouped = Dictionary(grouping: allSkills) { $0.sectionName ?? "Unassigned" }
        return grouped.map { key, value in
            (name: key, skills: value.sorted { ($0.name ?? "") < ($1.name ?? "") })
        }.sorted { $0.name < $1.name }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: AppConfiguration.UI.mediumPadding) {
            // Header
            HStack {
                Text("What skills are attempted?")
                    .font(.headline)
                    .fontWeight(.semibold)

                Spacer()

                Text("\(selectedCount) selected")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            // Quick Action Buttons
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: AppConfiguration.UI.listSpacing) {
                    QuickActionButton(
                        title: "Full Out"
                    ) { selectFullOut() }

                    QuickActionButton(
                        title: "Stunts"
                    ) { selectStunts() }

                    QuickActionButton(
                        title: "Tumbling"
                    ) { selectTumbling() }

                    QuickActionButton(
                        title: "Jumps"
                    ) { addJumps() }
                }
                .padding(.vertical, 4)
            }

            // Expandable Detail View
            if isExpanded {
                VStack(alignment: .leading, spacing: AppConfiguration.UI.mediumPadding) {
                    ForEach(groupedSkills, id: \.name) { group in
                         SkillSectionSelector(
                             section: group.name,
                             skills: group.skills,
                             selectedSkills: $selectedSkills,
                             excludedSkills: [], // Not used here
                             isExpanded: expandedSections.contains(group.name),
                             expandedSkills: $expandedSkills,
                             expandedStuntGroups: $expandedStuntGroups,
                             attemptedStuntGroups: $attemptedStuntGroups,
                             onToggleSection: {
                                // Toggle all skills in section
                                let allSelected = group.skills.allSatisfy { selectedSkills.contains($0) }
                                if allSelected {
                                    group.skills.forEach { selectedSkills.remove($0) }
                                } else {
                                    group.skills.forEach { selectedSkills.insert($0) }
                                }
                             },
                             onToggleSkill: { skill in
                                if selectedSkills.contains(skill) {
                                    selectedSkills.remove(skill)
                                } else {
                                    selectedSkills.insert(skill)
                                }
                             },
                             onToggleExpanded: {
                                if expandedSections.contains(group.name) {
                                    expandedSections.remove(group.name)
                                } else {
                                    expandedSections.insert(group.name)
                                }
                             }
                         )
                    }
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(AppConfiguration.UI.smallCornerRadius)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            // Expand/Collapse Button
            Button(action: { withAnimation { isExpanded.toggle() } }) {
                HStack {
                    Text(isExpanded ? "Hide Details" : "Show Details")
                        .font(.subheadline)
                        .foregroundColor(.blue)
                    Spacer()
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .foregroundColor(.blue)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(AppConfiguration.UI.cardCornerRadius)
    }

    // MARK: - Quick Actions

    private func selectFullOut() {
        selectedSkills = Set(allSkills)
    }

    private func selectStunts() {
        selectedSkills = Set(stuntingSkills)
    }

    private func selectTumbling() {
        selectedSkills = Set(tumblingSkills)
    }

    private func addJumps() {
        let jumpSet = Set(jumpingSkills)
        selectedSkills.formUnion(jumpSet)
    }
}
