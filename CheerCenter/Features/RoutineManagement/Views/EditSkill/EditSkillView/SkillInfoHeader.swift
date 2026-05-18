//
//  SkillInfoHeader.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/9/26.
//

import CoreData
import SwiftUI

/// Header displaying skill name, difficulty, and assignment status
struct SkillInfoHeader<AssignmentStatus: View>: View {
    let skill: Skill
    let assignmentStatus: AssignmentStatus

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(skill.name ?? "Unknown Skill")
                        .font(.title2)
                        .fontWeight(.semibold)
                        .accessibilityAddTraits(.isHeader)

                    Text(skill.difficulty ?? "Unknown Difficulty")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                Spacer()

                assignmentStatus
            }

            if skill.isSequence {
                HStack {
                    Image(systemName: "list.number")
                        .foregroundColor(AppConfiguration.Colors.primary)
                    Text("Sequence Skill")
                        .font(.caption)
                        .foregroundColor(AppConfiguration.Colors.primary)
                    Spacer()
                }
            }
        }
        .padding()
        .background(Color.gray.opacity(0.05))
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
    }
}
