//
//  SkillPicker.swift
//  CheerCenter
//
//  Created for architectural standardization.
//  Refactored for Unified UX.
//

import CoreData
import SwiftUI

/// Standardized picker for selecting a single skill (Core Data entity).
/// Uses a unified picker sheet instead of a simple dropdown for better UX with large lists.
struct SkillPicker: View {
    let title: String
    @Binding var selection: Skill?
    let skills: [Skill]
    @State private var isPresented = false

    init(_ title: String = "Skill", selection: Binding<Skill?>, skills: [Skill]) {
        self.title = title
        self._selection = selection
        self.skills = skills
    }

    var body: some View {
        Button(action: { isPresented = true }) {
            HStack {
                if let selection = selection {
                    SkillRow(skill: selection)
                } else {
                    Text(title)
                        .foregroundColor(AppConfiguration.Colors.placeholderText)
                }

                Spacer()

                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption)
                    .foregroundColor(AppConfiguration.Colors.secondaryText)
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                    .stroke(AppConfiguration.Colors.border)
                    .background(AppConfiguration.Colors.background)
            )
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $isPresented) {
            UnifiedRoutineSkillPicker(skills: skills, selection: $selection)
        }
    }
}

/// Unified sheet for picking a skill from a provided list (e.g. Routine Skills)
/// Matches the design of UnifiedSkillPickerView (Official Skills)
struct UnifiedRoutineSkillPicker: View {
    let skills: [Skill]
    @Binding var selection: Skill?
    @Environment(\.dismiss) private var dismiss

    @State private var searchText = ""

    struct SkillSectionData: Identifiable {
        let id: String
        let skills: [Skill]
    }

    private var filteredSkills: [Skill] {
        if searchText.isEmpty {
            return skills
        } else {
            return skills.filter { ($0.name ?? "").localizedCaseInsensitiveContains(searchText) }
        }
    }

    private var groupedSkills: [SkillSectionData] {
        let grouped = Dictionary(grouping: filteredSkills) { $0.sectionName ?? "Unassigned" }
        return grouped.keys.sorted().map { key in
            SkillSectionData(id: key, skills: grouped[key] ?? [])
        }
    }

    var body: some View {
        NavigationStack {
            contentList
                .searchable(text: $searchText, prompt: "Search skills")
                .navigationTitle("Select Skill")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }
                    ToolbarItem(placement: .destructiveAction) {
                        Button("Clear") {
                            selection = nil
                            dismiss()
                        }
                    }
                }
        }
    }

    @ViewBuilder
    private var contentList: some View {
        List {
            if !searchText.isEmpty && filteredSkills.isEmpty {
                Text("No skills found")
                    .foregroundColor(.secondary)
                    .listRowBackground(Color.clear)
            }

            ForEach(groupedSkills) { section in
                Section(header: Text(section.id)) {
                    ForEach(section.skills, id: \.objectID) { skill in
                        skillRow(for: skill)
                    }
                }
            }
        }
    }

    private func skillRow(for skill: Skill) -> some View {
        Button(action: {
            selection = skill
            dismiss()
        }) {
            HStack {
                SkillRow(skill: skill)
                Spacer()
                if selection == skill {
                    Image(systemName: "checkmark")
                        .foregroundColor(AppConfiguration.Colors.primary)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func skillRow(for skill: Skill) -> some View {
        Button(action: {
            selection = skill
            dismiss()
        }) {
            HStack {
                SkillRow(skill: skill)
                Spacer()
                if selection == skill {
                    Image(systemName: "checkmark")
                        .foregroundColor(AppConfiguration.Colors.primary)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
