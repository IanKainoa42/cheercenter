//
//  PerformanceOverviewCards.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/5/25.
//

import SwiftUI

struct PerformanceOverviewCards: View {
    let profile: AthletePerformanceProfile

    private var faultsSummary: String {
        "\(profile.performanceStats.majorFaults) major, \(profile.performanceStats.minorFaults) minor faults"
    }

    private var deductionsColor: Color {
        profile.performanceStats.totalDeductions > 0
            ? AppConfiguration.Colors.error
            : AppConfiguration.Colors.success
    }

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: AppConfiguration.UI.mediumPadding) {
            PerformanceCard(
                title: "Total Skills",
                value: "\(profile.workload.totalSkills)",
                subtitle: "Skills assigned in routine",
                color: AppConfiguration.Colors.info
            )
            PerformanceCard(
                title: "Points Contributed",
                value: String(format: "%.1f", profile.performanceStats.pointsContributed),
                subtitle: "Estimated team points",
                color: AppConfiguration.Colors.success
            )
            PerformanceCard(
                title: "Total Deductions",
                value: String(format: "%.1f", profile.performanceStats.totalDeductions),
                subtitle: faultsSummary,
                color: deductionsColor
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
        VStack(alignment: .leading, spacing: AppConfiguration.UI.smallPadding) {
            Text(title)
                .font(.headline)
                .foregroundColor(AppConfiguration.Colors.text)
            
            Text(value)
                .font(.title)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            Text(subtitle)
                .font(.caption)
                .foregroundColor(AppConfiguration.Colors.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(AppConfiguration.UI.cardPadding)
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                .fill(AppConfiguration.Colors.secondaryBackground)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title): \(value), \(subtitle)")
    }
}
