//
//  CompetitiveMetricsCard.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/5/25.
//

import SwiftUI

struct CompetitiveMetricsCard: View {
    let profile: AthletePerformanceProfile

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Competitive Metrics")
                .font(.title2)
                .fontWeight(.bold)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 16) {
                CompetitiveStatCard(
                    title: "VALOR Rating",
                    value: String(format: "%.0f", profile.competitiveMetrics.valorRating),
                    subtitle: "Overall performance score",
                    color: .purple
                )
                CompetitiveStatCard(
                    title: "MVP Probability",
                    value: "\(Int(profile.competitiveMetrics.mvpProbability * 100))%",
                    subtitle: "Likelihood of team MVP",
                    color: AppConfiguration.Colors.gold
                )
                CompetitiveStatCard(
                    title: "Hit Streak",
                    value: "\(profile.competitiveMetrics.longestHitStreak)",
                    subtitle: "Longest consecutive hits",
                    color: .green
                )
                CompetitiveStatCard(
                    title: "Clutch Rating",
                    value: String(format: "%.0f", profile.competitiveMetrics.clutchRating),
                    subtitle: "High-pressure performance",
                    color: .red
                )
            }
            
            // Season Totals
            VStack(alignment: .leading, spacing: 8) {
                Text("Season Totals")
                    .font(.headline)
                
                HStack {
                    SeasonTotal(title: "Attempts", value: profile.competitiveMetrics.seasonAttempts)
                    Spacer()
                    SeasonTotal(title: "Hits", value: profile.competitiveMetrics.seasonHits)
                    Spacer()
                    SeasonTotal(title: "Deductions", value: String(format: "%.1f", profile.competitiveMetrics.seasonDeductions))
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.largeCornerRadius)
                .fill(AppConfiguration.Colors.cardBackground)
                .shadow(color: AppConfiguration.UI.Shadow.color, radius: AppConfiguration.UI.Shadow.largeRadius, x: AppConfiguration.UI.Shadow.largeX, y: AppConfiguration.UI.Shadow.largeY)
        )
    }
}

private struct CompetitiveStatCard: View {
    let title: String
    let value: String
    let subtitle: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline)
                .fontWeight(.medium)
            
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            Text(subtitle)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                .fill(Color.secondary.opacity(0.1))
        )
    }
}

private struct SeasonTotal: View {
    let title: String
    let value: Any

    var body: some View {
        VStack(spacing: 2) {
            Text(verbatim: "\(value)")
                .font(.headline)
                .fontWeight(.bold)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}
