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
            
            HStack(spacing: 20) {
                TrendIndicator(title: "Improvement", value: profile.trendsData.improvementTrend, color: .green)
                TrendIndicator(title: "Consistency", value: profile.trendsData.consistencyTrend, color: .blue)
            }
            
            if !profile.trendsData.performanceOverTime.isEmpty {
                Text("Recent Sessions")
                    .font(.headline)
                
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 12) {
                    ForEach(profile.trendsData.performanceOverTime.suffix(8).reversed(), id: \.date) { dataPoint in
                        SessionDataPoint(dataPoint: dataPoint)
                    }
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

private struct TrendIndicator: View {
    let title: String
    let value: Double
    let color: Color

    var body: some View {
        VStack(spacing: 8) {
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
                .fill(Color.gray.opacity(0.1))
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
