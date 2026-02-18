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
            NavigationStack {
                RoutineSkillPickerSheet(skills: skills, selection: $selection)
            }
        }
    }
}

/// A wrapper around RoutineSkillList for sheet presentation
struct RoutineSkillPickerSheet: View {
    let skills: [Skill]
    @Binding var selection: Skill?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        RoutineSkillList(
            skills: skills,
            selectionMode: .single,
            singleSelection: $selection,
            multiSelection: .constant([])
        )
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
        .onChange(of: selection) { oldValue, newValue in
            if newValue != nil {
                dismiss()
            }
        }
    }
}
