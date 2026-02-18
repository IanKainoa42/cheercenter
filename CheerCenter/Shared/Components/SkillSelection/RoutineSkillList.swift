//
//  RoutineSkillList.swift
//  CheerCenter
//
//  Created by Jules on 10/26/24.
//

import CoreData
import SwiftUI

/// A unified list component for selecting skills from a routine.
/// Supports both Single and Multi selection modes.
/// Replaces duplicated logic in UnifiedRoutineSkillPicker and RunThruSetupView.
struct RoutineSkillList: View {
    // MARK: - Properties

    let skills: [Skill]
    let selectionMode: SkillSectionSelector.SelectionMode

    // Selection Bindings
    @Binding var singleSelection: Skill?
    @Binding var multiSelection: Set<Skill>

    // Configuration
    var excludedSkills: Set<Skill> = []

    // Advanced Mode Bindings (Optional)
    var expandedSkills: Binding<Set<Skill>>?
    var expandedStuntGroups: Binding<Set<StuntGroup>>?
    var attemptedStuntGroups: Binding<[Skill: Set<StuntGroup>]>?

    // External State Control (Optional)
    var expandedSectionsBinding: Binding<Set<String>>?
    var scrollable: Bool = true // Default to true for standalone usage (e.g. SkillPicker)

    // Internal State
    @State private var internalExpandedSections: Set<String> = []
    @State private var searchText = ""

    // MARK: - Computed Properties

    private var expandedSections: Binding<Set<String>> {
        expandedSectionsBinding ?? $internalExpandedSections
    }

    private var filteredSkills: [Skill] {
        if searchText.isEmpty {
            return skills
        } else {
            return skills.filter { ($0.name ?? "").localizedCaseInsensitiveContains(searchText) }
        }
    }

    private var groupedSkills: [(section: String, skills: [Skill])] {
        let grouped = Dictionary(grouping: filteredSkills) { $0.sectionName ?? "Unassigned" }
        return grouped.keys.sorted().map { key in
            (section: key, skills: grouped[key]!.sorted {
                let order1 = $0.displayOrder
                let order2 = $1.displayOrder
                if order1 != order2 {
                    return order1 < order2
                }
                return ($0.name ?? "") < ($1.name ?? "")
            })
        }
    }

    // MARK: - Body

    var body: some View {
        VStack(spacing: AppConfiguration.UI.mediumPadding) {
            // Search Bar
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                TextField("Search skills", text: $searchText)
                    .textFieldStyle(.plain)
                if !searchText.isEmpty {
                    Button(action: { searchText = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding(AppConfiguration.UI.smallPadding)
            .background(Color(.systemGray6))
            .cornerRadius(AppConfiguration.UI.smallCornerRadius)
            .padding(.horizontal)

            // Skill List
            if scrollable {
                ScrollView {
                    listContent
                }
            } else {
                listContent
            }
        }
    }

    @ViewBuilder
    private var listContent: some View {
        LazyVStack(spacing: AppConfiguration.UI.mediumPadding) {
            if groupedSkills.isEmpty {
                Text("No skills found")
                    .foregroundColor(.secondary)
                    .padding()
            } else {
                ForEach(groupedSkills, id: \.section) { group in
                    SkillSectionSelector(
                        section: group.section,
                        skills: group.skills,
                        selectedSkills: bindingForSection(group.skills),
                        excludedSkills: excludedSkills,
                        isExpanded: expandedSections.wrappedValue.contains(group.section),
                        selectionMode: selectionMode,
                        expandedSkills: expandedSkills,
                        expandedStuntGroups: expandedStuntGroups,
                        attemptedStuntGroups: attemptedStuntGroups,
                        onToggleSection: {
                            toggleSection(group.skills)
                        },
                        onToggleSkill: { skill in
                            toggleSkill(skill)
                        },
                        onToggleExpanded: {
                            toggleExpansion(for: group.section)
                        }
                    )
                }
            }
        }
        .padding(.horizontal)
        .padding(.bottom, AppConfiguration.UI.largePadding)
    }

    // MARK: - Helpers

    private func bindingForSection(_ sectionSkills: [Skill]) -> Binding<Set<Skill>> {
        Binding(
            get: {
                if selectionMode == .single {
                    if let selected = singleSelection, sectionSkills.contains(selected) {
                        return [selected]
                    }
                    return []
                } else {
                    return multiSelection
                }
            },
            set: { _ in
                // Mutations handled by callbacks
            }
        )
    }

    private func toggleSection(_ skills: [Skill]) {
        guard selectionMode == .multi else { return }

        let allSelected = skills.allSatisfy { multiSelection.contains($0) }
        if allSelected {
            skills.forEach { multiSelection.remove($0) }
        } else {
            skills.forEach { multiSelection.insert($0) }
        }
    }

    private func toggleSkill(_ skill: Skill) {
        if selectionMode == .single {
            singleSelection = skill
        } else {
            if multiSelection.contains(skill) {
                multiSelection.remove(skill)
            } else {
                multiSelection.insert(skill)
            }
        }
    }

    private func toggleExpansion(for section: String) {
        if expandedSections.wrappedValue.contains(section) {
            expandedSections.wrappedValue.remove(section)
        } else {
            expandedSections.wrappedValue.insert(section)
        }
    }
}
