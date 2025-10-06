//
//  PerformanceOverviewCards.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/5/25.
//

import SwiftUI

struct PerformanceOverviewCards: View {
    let profile: AthletePerformanceProfile

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 16) {
            PerformanceCard(
                title: "Total Skills",
                value: "\(profile.workload.totalSkills)",
                subtitle: "Skills assigned in routine",
                color: .blue
            )
            PerformanceCard(
                title: "Points Contributed",
                value: String(format: "%.1f", profile.performanceStats.pointsContributed),
                subtitle: "Estimated team points",
                color: .green
            )
            PerformanceCard(
                title: "Major Faults",
                value: "\(profile.performanceStats.majorFaults)",
                subtitle: "Critical errors to address",
                color: .red
            )
            PerformanceCard(
                title: "Recent Form",
                value: profile.trendsData.recentForm.rawValue,
                subtitle: "Current performance level",
                color: profile.trendsData.recentForm.color
            )
        }
    }
}

private struct PerformanceCard: View {
    let title: String
    let value: String
    let subtitle: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
                .foregroundColor(.primary)
            
            Text(value)
                .font(.title)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            Text(subtitle)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.secondarySystemBackground))
        )
    }
}
