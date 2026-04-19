//
//  RoutineSkillList.swift
//  CheerCenter
//
//  Created by Jules for Unified Skill Selection.
//

import CoreData
import SwiftUI
import UIKit

/// Unified list component for selecting skills from a routine.
/// Supports both single (Picker) and multi (Run-Thru/Session) selection modes.
/// Handles grouping, filtering, and expansion internally while delegating state to bindings.
struct RoutineSkillList: View {

    // MARK: - Core Data
    let skills: [Skill]
    var selectionMode: SelectionMode = .multi
    var singleSelection: Binding<Skill?>? = nil
    var multiSelection: Binding<Set<Skill>>? = nil

    // MARK: - Configuration
    var excludedSkills: Set<Skill> = []
    var showSearch: Bool = true
    var scrollable: Bool = true // Default to true for standalone sheets

    // MARK: - Detailed Mode Bindings (Optional)
    // If provided, enables detailed expansion logic
    var expandedSkills: Binding<Set<Skill>>?
    var expandedStuntGroups: Binding<Set<StuntGroup>>?
    var attemptedStuntGroups: Binding<[Skill: Set<StuntGroup>]>?

    // MARK: - Internal State
    @State private var searchText = ""
    @State private var internalExpandedSections: Set<String> = []

    // Allow external control of expanded sections if needed, otherwise use internal
    var externalExpandedSections: Binding<Set<String>>?

    // MARK: - Environment
    @Environment(\.dismiss) private var dismiss

    // MARK: - Computed Properties

    private var isMultiSelection: Bool {
        selectionMode == .multi
    }

    private var expandedSectionsBinding: Binding<Set<String>> {
        externalExpandedSections ?? $internalExpandedSections
    }

    private var filteredSkills: [Skill] {
        if searchText.isEmpty {
            return skills
        } else {
            return skills.filter { ($0.name ?? "").localizedCaseInsensitiveContains(searchText) }
        }
    }

    private var groupedSkills: [(name: String, skills: [Skill])] {
        // ⚡ Bolt: Single pass aggregation instead of Dictionary(grouping:) + map + sorted
        var result: [String: [Skill]] = [:]
        for skill in filteredSkills {
            let key = skill.sectionName ?? "Unassigned"
            var list = result[key] ?? []
            list.append(skill)
            result[key] = list
        }
        return result.map { key, value in
            (name: key, skills: value)
        }.sorted { $0.name < $1.name }
    }

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            if showSearch {
                // Inline search bar if not using .searchable modifier (for embedded usage)
                // However, standard is .searchable.
                // If embedded in a ScrollView, .searchable might not work well.
                // Let's rely on .searchable at the call site if scrollable is true.
                // If scrollable is false, we might need a custom search bar?
                // The prompt says "It supports search filtering".
                // Let's implement a simple custom search bar if scrollable is false (embedded),
                // or rely on .searchable if scrollable is true (list).
                // Actually, let's keep it simple and use a custom search field if showSearch is true, regardless of scrollable.
                // This avoids navigation stack dependency issues.
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(AppConfiguration.Colors.secondaryText)
                        .accessibilityHidden(true)
                    TextField("Search skills", text: $searchText)
                        .textFieldStyle(.plain)
                        .accessibilityLabel("Search skills")
                        .submitLabel(.search)
                    if !searchText.isEmpty {
                        Button(action: {
                            searchText = ""
                            let generator = UIImpactFeedbackGenerator(style: .light)
                            generator.impactOccurred()
                        }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(AppConfiguration.Colors.secondaryText)
                                .frame(minWidth: 44, minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Clear search")
                    }
                }
                .padding(AppConfiguration.UI.smallPadding)
                .background(Color(.systemGray6))
                .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
                .padding(.horizontal)
                .padding(.bottom, AppConfiguration.UI.smallPadding)
            }

            if scrollable {
                if #available(iOS 16.0, *) {
                    ScrollView {
                        content
                    }
                    .scrollDismissesKeyboard(.interactively)
                } else {
                    ScrollView {
                        content
                    }
                }
            } else {
                content
            }
        }
    }

    private var content: some View {
        VStack(spacing: 12) {
            if groupedSkills.isEmpty {
                Text(searchText.isEmpty ? "No skills available" : "No matching skills")
                    .foregroundColor(AppConfiguration.Colors.secondaryText)
                    .padding()
            } else {
                ForEach(groupedSkills, id: \.name) { group in
                    SkillSectionSelector(
                        section: group.name,
                        skills: group.skills,
                        selectedSkills: selectedSkillsBinding(for: group.skills),
                        excludedSkills: excludedSkills,
                        showBulkSelection: isMultiSelection,
                        isExpanded: expandedSectionsBinding.wrappedValue.contains(group.name),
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
                            toggleExpansion(group.name)
                        }
                    )
                }
            }
        }
        .padding(.horizontal, scrollable ? 16 : 0) // Add padding if scrollable, else assume parent handles it
        .padding(.bottom, scrollable ? 16 : 0)
    }

    // MARK: - Logic

    private func selectedSkillsBinding(for sectionSkills: [Skill]) -> Binding<Set<Skill>> {
        switch selectionMode {
        case .single:
            // Create a temporary binding for display purposes
            return Binding(
                get: {
                    if let binding = singleSelection, let selected = binding.wrappedValue, sectionSkills.contains(selected) {
                        return [selected]
                    }
                    return []
                },
                set: { _ in } // Set is handled by onToggleSkill
            )
        case .multi:
            return multiSelection ?? .constant([])
        case .none:
            return .constant([])
        }
    }

    private func toggleSection(_ sectionSkills: [Skill]) {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
        switch selectionMode {
        case .single, .none:
            // Single selection doesn't support bulk toggle
            break
        case .multi:
            guard let binding = multiSelection else { return }
            let allSelected = sectionSkills.allSatisfy { binding.wrappedValue.contains($0) }
            if allSelected {
                sectionSkills.forEach { binding.wrappedValue.remove($0) }
            } else {
                sectionSkills.forEach { binding.wrappedValue.insert($0) }
            }
        }
    }

    private func toggleSkill(_ skill: Skill) {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
        switch selectionMode {
        case .single:
            guard let binding = singleSelection else { return }
            if binding.wrappedValue == skill {
                binding.wrappedValue = nil
            } else {
                binding.wrappedValue = skill
                // Auto-dismiss if presented as a sheet (common picker behavior)
                // Wait, if we dismiss immediately, we might not see the checkmark animation.
                // Let's delay slightly or let the parent handle it?
                // Standard picker behavior usually dismisses on selection.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                    dismiss()
                }
            }
        case .multi:
            guard let binding = multiSelection else { return }
            if binding.wrappedValue.contains(skill) {
                binding.wrappedValue.remove(skill)
            } else {
                binding.wrappedValue.insert(skill)
            }
        case .none:
            break
        }
    }

    private func toggleExpansion(_ sectionName: String) {
        if expandedSectionsBinding.wrappedValue.contains(sectionName) {
            expandedSectionsBinding.wrappedValue.remove(sectionName)
        } else {
            expandedSectionsBinding.wrappedValue.insert(sectionName)
        }
    }
}
