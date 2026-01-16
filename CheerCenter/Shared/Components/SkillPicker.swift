//
//  SkillPicker.swift
//  CheerCenter
//
//  Created for architectural standardization.
//

import CoreData
import SwiftUI

/// Standardized picker for selecting a single skill (Core Data entity).
/// Complies with UX standards for icons and difficulty display.
struct SkillPicker: View {
    let title: String
    @Binding var selection: Skill?
    let skills: [Skill]

    init(_ title: String = "Skill", selection: Binding<Skill?>, skills: [Skill]) {
        self.title = title
        self._selection = selection
        self.skills = skills
    }

    var body: some View {
        Picker(title, selection: $selection) {
            Label {
                Text("None")
                    .foregroundColor(.secondary)
            } icon: {
                Image(systemName: "circle.slash")
                    .foregroundColor(.secondary)
            }
            .tag(nil as Skill?)
            .accessibilityLabel("Clear selection")

            ForEach(skills, id: \.objectID) { skill in
                HStack {
                    Text(skill.name ?? "Unknown")
                    if let difficulty = skill.difficulty {
                        Spacer()
                        DifficultyBadge(difficulty: difficulty)
                    }
                }
                .tag(skill as Skill?)
            }
        }
        .pickerStyle(.menu)
    }
}
