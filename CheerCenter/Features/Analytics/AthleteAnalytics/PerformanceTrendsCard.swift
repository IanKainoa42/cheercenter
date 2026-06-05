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
        VStack(alignment: .leading, spacing: 16) {
            Text("Performance Trends")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(AppConfiguration.Colors.text)
            
            HStack(spacing: 20) {
                TrendIndicator(title: "Improvement", value: profile.trendsData.improvementTrend, color: AppConfiguration.Colors.success)
                TrendIndicator(title: "Consistency", value: profile.trendsData.consistencyTrend, color: AppConfiguration.Colors.info)
            }
            
            if !profile.trendsData.performanceOverTime.isEmpty {
                Text("Recent Sessions")
                    .font(.headline)
                    .foregroundColor(AppConfiguration.Colors.text)
                
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 12) {
                    ForEach(profile.trendsData.performanceOverTime.suffix(8).reversed(), id: \.date) { dataPoint in
                        SessionDataPoint(dataPoint: dataPoint)
                    }
                }
            }
        }
        .padding(AppConfiguration.UI.cardPadding)
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.largeCornerRadius)
                .fill(AppConfiguration.Colors.cardBackground)
                .shadow(color: AppConfiguration.UI.Shadow.color, radius: AppConfiguration.UI.Shadow.largeRadius, x: AppConfiguration.UI.Shadow.largeX, y: AppConfiguration.UI.Shadow.largeY)
        )
    }
}

private struct TrendIndicator: View {
    let title: String
    let value: Double
    let color: Color

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text(title)
                    .font(.subheadline)
                    .foregroundColor(AppConfiguration.Colors.secondaryText)
                
                Spacer()
                
                Image(systemName: value > 0 ? "arrow.up.right" : value < 0 ? "arrow.down.right" : "arrow.right")
                    .foregroundColor(value > 0 ? AppConfiguration.Colors.success : value < 0 ? AppConfiguration.Colors.error : AppConfiguration.Colors.tertiaryText)
            }
            
            ProgressView(value: abs(value))
                .progressViewStyle(LinearProgressViewStyle(tint: color))
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue("\(Int(abs(value) * 100)) percent")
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
                .foregroundColor(AppConfiguration.Colors.secondaryText)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                .fill(AppConfiguration.Colors.secondaryBackground)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(Int(dataPoint.hitRate * 100)) percent hit rate on \(dataPoint.date.formatted(date: .abbreviated, time: .omitted))")
    }

    private func hitRateColor(_ hitRate: Double) -> Color {
        switch hitRate {
        case 0.8...:
            return AppConfiguration.Colors.success
        case 0.6..<0.8:
            return AppConfiguration.Colors.info
        case 0.4..<0.6:
            return AppConfiguration.Colors.warning
        default:
            return AppConfiguration.Colors.error
        }
    }
}
