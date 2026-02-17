//
//  SkillRow.swift
//  CheerCenter
//
//  Created for architectural standardization.
//

import CoreData
import SwiftUI

/// Standardized row for displaying a Skill (Core Data entity).
/// Shows the skill name and its difficulty badge.
struct SkillRow: View {
    let skill: Skill

    var body: some View {
        HStack {
            Text(skill.name ?? "Unknown Skill")
                .foregroundColor(.primary)
                .lineLimit(1)
                .truncationMode(.tail)

            Spacer()

            if let difficulty = skill.difficulty, !difficulty.isEmpty {
                DifficultyBadge(difficulty: difficulty)
            }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(skillAccessibilityLabel)
    }

    private var skillAccessibilityLabel: String {
        var label = skill.name ?? "Unknown Skill"
        if let difficulty = skill.difficulty, !difficulty.isEmpty {
            label += ", Difficulty: \(difficulty)"
        }
        return label
    }
}
