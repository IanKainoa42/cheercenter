//
//  CategoryBreakdownView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CheerRulesKit
import SwiftUI

struct CategoryBreakdownView: View {
    let score: RoutineScore
    let teamSize: Int
    @EnvironmentObject var scoringEngine: RoutineScoringEngine
    @State private var showGlossary = false

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Text("Category Breakdown")
                    .font(.title2)
                    .fontWeight(.bold)

                Spacer()

                Button {
                    showGlossary = true
                } label: {
                    Image(systemName: "questionmark.circle")
                        .font(.title3)
                        .foregroundColor(.secondary)
                }
                .accessibilityLabel("Score Abbreviation Glossary")
            }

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
        .background(AppConfiguration.Colors.secondaryBackground)
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
        .sheet(isPresented: $showGlossary) {
            GlossaryView()
        }
    }
}
