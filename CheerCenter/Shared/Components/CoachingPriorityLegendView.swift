//
//  CoachingPriorityLegendView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 4/9/26.
//

import SwiftUI

/// Legend for coaching guidance priority dot colors.
struct CoachingPriorityLegendView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Priority Levels")
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(.secondary)
                .accessibilityAddTraits(.isHeader)

            VStack(alignment: .leading, spacing: 12) {
                legendRow(
                    color: .red,
                    label: "High Priority",
                    description: "Critical improvement needed — address immediately for the biggest score impact"
                )
                legendRow(
                    color: .orange,
                    label: "Medium Priority",
                    description: "Notable improvement opportunity — address when high priorities are resolved"
                )
                legendRow(
                    color: .green,
                    label: "Low Priority",
                    description: "Minor refinement — routine is solid in this area with small room for improvement"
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
    CoachingPriorityLegendView()
        .padding()
}
