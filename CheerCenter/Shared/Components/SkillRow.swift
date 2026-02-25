//
//  SkillRow.swift
//  CheerCenter
//
//  Created for architectural standardization.
//

import CoreData
import SwiftUI

/// Standardized row for displaying a Skill (Core Data entity).
/// Wrapper around StandardSkillRow for backward compatibility.
struct SkillRow: View {
    let skill: Skill

    var body: some View {
        StandardSkillRow(
            skill: skill,
            showDifficulty: true
        )
    }
}
