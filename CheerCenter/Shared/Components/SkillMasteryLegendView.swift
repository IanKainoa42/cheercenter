//
//  SkillMasteryLegendView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 4/9/26.
//

import SwiftUI

/// Legend for skill mastery status colors shown in athlete analytics.
struct SkillMasteryLegendView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Skill Mastery Levels")
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(.secondary)
                .accessibilityAddTraits(.isHeader)

            VStack(alignment: .leading, spacing: 12) {
                legendRow(
                    color: AppConfiguration.Colors.success,
                    label: "Mastered",
                    description: "90%+ hit rate — skill is consistent and reliable"
                )
                legendRow(
                    color: AppConfiguration.Colors.info,
                    label: "Proficient",
                    description: "70–89% hit rate — skill is solid but has occasional misses"
                )
                legendRow(
                    color: AppConfiguration.Colors.warning,
                    label: "Developing",
                    description: "50–69% hit rate — skill needs more practice"
                )
                legendRow(
                    color: AppConfiguration.Colors.error,
                    label: "Struggling",
                    description: "Below 50% hit rate — skill requires focused attention"
                )
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                .fill(Color(UIColor.secondarySystemBackground))
        )
    }

    private func legendRow(color: Color, label: String, description: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Circle()
                .fill(color)
                .frame(width: 12, height: 12)
                .padding(.top, 4)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)

                Text(description)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label): \(description)")
    }
}

#Preview {
    SkillMasteryLegendView()
        .padding()
}
