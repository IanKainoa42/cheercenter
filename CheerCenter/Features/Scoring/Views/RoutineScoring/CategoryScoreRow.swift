//
//  CategoryScoreRow.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CheerRulesKit
import SwiftUI

struct CategoryScoreRow: View {
    let title: String
    let score: CategoryScore
    let teamSize: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                    .font(.headline)
                Spacer()
                Text(
                    "\(String(format: "%.2f", score.total)) / \(String(format: "%.2f", score.maxTotal))"
                )
                .font(.headline)
                .fontWeight(.bold)
            }

            // Progress bar using maxTotal as the scale
            ProgressView(value: score.total, total: score.maxTotal)
                .progressViewStyle(LinearProgressViewStyle(tint: .accentColor))
                .accessibilityHidden(true)

            // Score Breakdown
            HStack(spacing: 12) {
                Text(String(format: "Diff: %.1f", score.difficulty))

                if score.maxDegreeOfDifficulty > 0 {
                    Text(String(format: "DoD: %.1f", score.degreeOfDifficulty))
                }

                if score.maxParticipationBonus > 0 {
                    Text(String(format: "Max Part: %.1f", score.maxParticipationBonus))
                }
            }
            .font(.caption)
            .foregroundColor(.secondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue("\(Int((score.total / max(1, score.maxTotal)) * 100)) percent")
    }
}
