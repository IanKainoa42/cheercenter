//
//  SkillPerformanceSection.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/9/26.
//

import SwiftUI

/// Section displaying performance analytics for a skill
struct SkillPerformanceSection: View {
    let summary: TeamSkillPerformanceSummary

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Performance Analytics")
                    .font(.headline)
                    .foregroundColor(.secondary)
                Spacer()
            }

            VStack(spacing: 12) {
                // Hit rate
                HStack {
                    Text("Hit Rate:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("\(Int(summary.hitRate * 100))%")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(
                            summary.hitRate >= 0.8
                                ? .green : summary.hitRate >= 0.6 ? .orange : .red)
                }

                // Attempts
                HStack {
                    Text("Total Attempts:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("\(summary.totals.attempts)")
                        .font(.subheadline)
                        .fontWeight(.medium)
                }

                // Hits
                HStack {
                    Text("Hits:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("\(summary.hitCount)")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.green)
                }

                // Misses
                HStack {
                    Text("Misses:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("\(summary.missCount)")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.red)
                }

                // Average deduction
                HStack {
                    Text("Avg Deduction:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(String(format: "%.2f", summary.totals.averageDeduction))
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(
                            summary.totals.averageDeduction < 0.5
                                ? .green : summary.totals.averageDeduction < 1.0 ? .orange : .red)
                }
            }
        }
        .padding()
        .background(AppConfiguration.Colors.primary.opacity(0.05))
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
    }
}
