//
//  SkillHeaderView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/9/26.
//

import CoreData
import SwiftUI

/// Header displaying skill name, difficulty, and section
struct SkillHeaderView: View {
    let skill: Skill

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(skill.name ?? "Unknown Skill")
                .font(.title2.weight(.semibold))
                .accessibilityAddTraits(.isHeader)

            HStack {
                Text(skill.difficulty ?? "Unknown Difficulty")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                Spacer()

                Text(skill.sectionName ?? "Unknown Section")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                .fill(Color.gray.opacity(0.1))
        )
    }
}
