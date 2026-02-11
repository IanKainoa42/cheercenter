//
//  CategoryBreakdownView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import SwiftUI

struct CategoryBreakdownView: View {
    let score: RoutineScore
    let teamSize: Int
    @EnvironmentObject var scoringEngine: RoutineScoringEngine

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Category Breakdown")
                .font(.title2)
                .fontWeight(.bold)

            CategoryScoreRow(
                title: "Standing Tumbling", score: score.standingTumbling, teamSize: teamSize)
            CategoryScoreRow(
                title: "Running Tumbling", score: score.runningTumbling, teamSize: teamSize)
            CategoryScoreRow(title: "Stunts", score: score.stunts, teamSize: teamSize)
            CategoryScoreRow(title: "Tosses", score: score.tosses, teamSize: teamSize)
            CategoryScoreRow(title: "Jumps", score: score.jumps, teamSize: teamSize)
            CategoryScoreRow(title: "Pyramid", score: score.pyramid, teamSize: teamSize)

            // Pyramid details
            if !scoringEngine.pyramidSkills.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Pyramid Skills (\(scoringEngine.pyramidSkills.count))")
                        .font(.headline)
                    Text(scoringEngine.pyramidSkills.joined(separator: ", "))
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding()
        .background(Color.gray.opacity(0.12))
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
    }
}
