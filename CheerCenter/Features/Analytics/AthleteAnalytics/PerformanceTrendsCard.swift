//
//  PerformanceTrendsCard.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/5/25.
//

import SwiftUI

struct PerformanceTrendsCard: View {
    let profile: AthletePerformanceProfile

    var body: some View {
        VStack(alignment: .leading, spacing: AppConfiguration.UI.mediumPadding) {
            Text("Performance Trends")
                .font(.title2)
                .fontWeight(.bold)
            
            HStack(spacing: AppConfiguration.UI.mediumPadding) {
                TrendIndicator(title: "Improvement", value: profile.trendsData.improvementTrend, color: .green)
                TrendIndicator(title: "Consistency", value: profile.trendsData.consistencyTrend, color: .blue)
            }
            
            if !profile.trendsData.performanceOverTime.isEmpty {
                Text("Recent Sessions")
                    .font(.headline)
                
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: AppConfiguration.UI.smallPadding) {
                    ForEach(profile.trendsData.performanceOverTime.suffix(8).reversed(), id: \.date) { dataPoint in
                        SessionDataPoint(dataPoint: dataPoint)
                    }
                }
            }
        }
        .padding(AppConfiguration.UI.mediumPadding)
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.cardCornerRadius)
                .fill(AppConfiguration.Colors.cardBackground)
                .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
        )
    }
}

private struct TrendIndicator: View {
    let title: String
    let value: Double
    let color: Color

    var body: some View {
        VStack(spacing: AppConfiguration.UI.smallPadding) {
            HStack {
                Text(title)
                    .font(.subheadline)
                
                Spacer()
                
                Image(systemName: value > 0 ? "arrow.up.right" : value < 0 ? "arrow.down.right" : "arrow.right")
                    .foregroundColor(value > 0 ? .green : value < 0 ? .red : .gray)
            }
            
            ProgressView(value: abs(value))
                .progressViewStyle(LinearProgressViewStyle(tint: color))
        }
    }
}

private struct SessionDataPoint: View {
    let dataPoint: PerformanceDataPoint

    var body: some View {
        VStack(spacing: 4) {
            Text("\(Int(dataPoint.hitRate * 100))%")
                .font(.caption)
                .fontWeight(.bold)
                .foregroundColor(hitRateColor(dataPoint.hitRate))
            
            Text(dataPoint.date, style: .date)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                .fill(AppConfiguration.Colors.secondaryBackground)
        )
    }

    private func hitRateColor(_ hitRate: Double) -> Color {
        switch hitRate {
        case 0.8...:
            return .green
        case 0.6..<0.8:
            return .blue
        case 0.4..<0.6:
            return .orange
        default:
            return .red
        }
    }
}
