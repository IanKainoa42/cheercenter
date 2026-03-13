//
//  AssignmentDescriptionView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/9/26.
//

import SwiftUI

/// Description of the assignment type (individual vs group)
struct AssignmentDescriptionView: View {
    let isStuntSkill: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: isStuntSkill ? "person.3.fill" : "person.fill")
                    .foregroundColor(AppConfiguration.Colors.primary)

                Text(isStuntSkill ? "Group Skill Assignment" : "Individual Skill Assignment")
                    .font(.headline)
            }

            Text(
                isStuntSkill
                    ? "Set how many full stunt groups throw this skill, or open a specific group if you want named positions."
                    : "This skill can be assigned to individual athletes."
            )
            .font(.subheadline)
            .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                .fill(AppConfiguration.Colors.primary.opacity(0.1))
        )
    }
}
