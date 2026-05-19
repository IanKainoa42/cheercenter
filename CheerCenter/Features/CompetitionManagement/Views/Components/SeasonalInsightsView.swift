import SwiftUI

// MARK: - Seasonal Insights View

/// Aggregated analytics across all team competitions
struct SeasonalInsightsView: View {
    let competitions: [Competition]

    private var analytics: SeasonalAnalytics {
        SeasonalAnalytics(competitions: competitions)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            headerSection

            if competitions.isEmpty {
                emptyStateView
            } else {
                // Overview stats
                overviewCards

                // Trends
                trendsSection

                // Deductions by type
                if !analytics.totalDeductionsByType.isEmpty {
                    deductionBreakdown
                }
            }
        }
        .padding()
        .background(AppConfiguration.Colors.secondaryBackground)
        .cornerRadius(AppConfiguration.UI.largeCornerRadius)
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack {
            Label("Season Insights", systemImage: "chart.line.uptrend.xyaxis")
                .font(.headline)
                .foregroundColor(.secondary)

            Spacer()

            Text("\(competitions.count) competitions")
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }

    // MARK: - Empty State

    private var emptyStateView: some View {
        VStack(spacing: 8) {
            Image(systemName: "trophy.circle")
                .font(.largeTitle)
                .foregroundColor(.secondary.opacity(0.5))
            Text("Add competitions to see insights")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
    }

    // MARK: - Overview Cards

    private var overviewCards: some View {
        HStack(spacing: 12) {
            // Average Score
            VStack(alignment: .leading, spacing: 4) {
                Text("Avg Score")
                    .overlineStyle()
                Text(String(format: "%.1f", analytics.averageTotalScore))
                    .font(.title2)
                    .fontWeight(.bold)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Average Score: \(String(format: "%.1f", analytics.averageTotalScore))")

            // Best Competition
            if let best = analytics.bestCompetition {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Best")
                        .overlineStyle()
                    Text(String(format: "%.1f", best.totalScore))
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.green)
                    Text(best.name ?? "")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Best Score: \(String(format: "%.1f", best.totalScore)), \(best.name ?? "")")
            }
        }
    }

    // MARK: - Trends Section

    private var trendsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Trends")
                .font(.subheadline)
                .fontWeight(.semibold)

            if analytics.trendData.isEmpty {
                Text("Not enough data for trends")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .italic()
            } else {
                VStack(spacing: 6) {
                    // Show top 3 improving and declining
                    let improving = analytics.trendData.filter { $0.trend > 0.05 }.prefix(2)
                    let declining = analytics.trendData.filter { $0.trend < -0.05 }.prefix(2)

                    ForEach(Array(improving)) { trend in
                        TrendRow(trend: trend, isImproving: true)
                    }

                    ForEach(Array(declining)) { trend in
                        TrendRow(trend: trend, isImproving: false)
                    }

                    if improving.isEmpty && declining.isEmpty {
                        Text("Scores are stable")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
    }

    // MARK: - Deduction Breakdown

    private var deductionBreakdown: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Total Deductions by Type")
                .font(.subheadline)
                .fontWeight(.semibold)

            VStack(spacing: 4) {
                ForEach(
                    analytics.totalDeductionsByType.sorted { $0.value > $1.value }, id: \.key
                ) { status, amount in
                    HStack {
                        Text(status.rawValue)
                            .font(.caption)
                        Spacer()
                        Text(String(format: "-%.2f", amount))
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.red)
                    }
                }
            }
        }
    }
}

// MARK: - Trend Row

private struct TrendRow: View {
    let trend: SeasonalAnalytics.CategoryTrend
    let isImproving: Bool

    var body: some View {
        HStack {
            Image(systemName: isImproving ? "arrow.up.right" : "arrow.down.right")
                .font(.caption)
                .foregroundColor(isImproving ? .green : .red)

            Text(trend.category.rawValue)
                .font(.caption)

            Spacer()

            Text(String(format: "%+.2f", trend.trend))
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(isImproving ? .green : .red)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(trend.category.rawValue) trend: \(isImproving ? "Improving by" : "Declining by") \(String(format: "%.2f", abs(trend.trend)))")
    }
}

// MARK: - Preview

#Preview {
    SeasonalInsightsView(competitions: [])
        .padding()
}
