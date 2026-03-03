import SwiftUI

// MARK: - Competition Analytics View

/// Main analytics dashboard for a competition
struct CompetitionAnalyticsView: View {
    let competition: Competition

    private var analyticsData: [ScoreAnalyticsItem] {
        CompetitionAnalytics.analyzeScores(competition.scoreSheetsArray)
    }

    private var groupedProficiency: [GroupProficiency] {
        CompetitionAnalytics.calculateGroupProficiency(analyticsData)
    }

    private var priorityTargets: [ScoreAnalyticsItem] {
        CompetitionAnalytics.priorityTargets(analyticsData)
    }

    private var totalPossible: Double {
        competition.scoreSheetsArray.reduce(0) { $0 + $1.maxScore }
    }

    private var totalEarned: Double {
        competition.scoreSheetsArray.reduce(0) { $0 + $1.finalScore }
    }

    private var totalDeductions: Double {
        competition.deductionsArray.reduce(0) { $0 + $1.amount }
    }

    private var efficiency: Double {
        guard totalPossible > 0 else { return 0 }
        return ((totalEarned - totalDeductions) / totalPossible) * 100
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Header with competition info and totals
                headerSection

                // Summary cards
                summaryCards

                // Gap Analysis
                gapAnalysisSection

                // Two-column layout for proficiency and priority
                HStack(alignment: .top, spacing: 16) {
                    proficiencySection
                    priorityTargetsSection
                }

                // Deductions summary
                if !competition.deductionsArray.isEmpty {
                    deductionsSummary
                }
            }
            .padding()
        }
    }

    // MARK: - Header Section

    private var headerSection: some View {
        VStack(spacing: 8) {
            Text(competition.name ?? "Competition")
                .font(.title)
                .fontWeight(.bold)

            if let date = competition.date {
                Text(date.formatted(date: .long, time: .omitted))
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            if let location = competition.location, !location.isEmpty {
                Text(location)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(AppConfiguration.Colors.secondaryBackground)
        .cornerRadius(AppConfiguration.UI.largeCornerRadius)
    }

    // MARK: - Summary Cards

    private var summaryCards: some View {
        HStack(spacing: 12) {
            // Grand Total
            VStack(alignment: .leading, spacing: 4) {
                Text("Grand Total")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .textCase(.uppercase)
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(String(format: "%.1f", totalEarned - totalDeductions))
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(.green)
                    Text("/ \(String(format: "%.1f", totalPossible))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(AppConfiguration.Colors.secondaryBackground)
            .cornerRadius(AppConfiguration.UI.largeCornerRadius)

            // Performance Yield
            VStack(alignment: .leading, spacing: 4) {
                Text("Performance Yield")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .textCase(.uppercase)
                Text(String(format: "%.1f%%", efficiency))
                    .font(.title)
                    .fontWeight(.bold)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(AppConfiguration.Colors.secondaryBackground)
            .cornerRadius(AppConfiguration.UI.largeCornerRadius)
        }
    }

    // MARK: - Gap Analysis Section

    private var gapAnalysisSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Gap Analysis", systemImage: "chart.bar.fill")
                    .font(.headline)
                    .foregroundColor(.secondary)

                Spacer()

                HStack(spacing: 12) {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(Color.green)
                            .frame(width: 8, height: 8)
                        Text("Earned")
                            .font(.caption2)
                    }
                    HStack(spacing: 4) {
                        Circle()
                            .fill(Color.red)
                            .frame(width: 8, height: 8)
                        Text("Lost")
                            .font(.caption2)
                    }
                }
            }

            Text("Controllable points above base scores")
                .font(.caption)
                .foregroundColor(.secondary)

            VStack(spacing: 8) {
                ForEach(analyticsData) { item in
                    GapAnalysisBar(item: item)
                }
            }
        }
        .padding()
        .background(AppConfiguration.Colors.secondaryBackground)
        .cornerRadius(AppConfiguration.UI.largeCornerRadius)
    }

    // MARK: - Proficiency Section

    private var proficiencySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Proficiency Map", systemImage: "target")
                .font(.headline)
                .foregroundColor(.secondary)

            if !groupedProficiency.isEmpty {
                ProficiencyRadarView(groupData: groupedProficiency)
            } else {
                CompactEmptyStateView(
                    message: "No data available",
                    systemImage: "chart.bar",
                    style: .plain
                )
                .padding()
            }
        }
        .padding()
        .background(AppConfiguration.Colors.secondaryBackground)
        .cornerRadius(AppConfiguration.UI.largeCornerRadius)
    }

    // MARK: - Priority Targets Section

    private var priorityTargetsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Priority Targets", systemImage: "arrow.down.circle")
                .font(.headline)
                .foregroundColor(.red)

            if priorityTargets.isEmpty {
                CompactEmptyStateView(
                    message: "No improvement areas",
                    systemImage: "checkmark.circle",
                    style: .plain
                )
            } else {
                VStack(spacing: 8) {
                    ForEach(Array(priorityTargets.enumerated()), id: \.element.id) { index, item in
                        PriorityTargetRow(item: item, rank: index + 1)
                    }
                }
            }
        }
        .padding()
        .background(AppConfiguration.Colors.secondaryBackground)
        .cornerRadius(AppConfiguration.UI.largeCornerRadius)
    }

    // MARK: - Deductions Summary

    private var deductionsSummary: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Deductions", systemImage: "minus.circle.fill")
                    .font(.headline)
                    .foregroundColor(.red)

                Spacer()

                Text(String(format: "-%.2f pts", totalDeductions))
                    .font(.headline)
                    .foregroundColor(.red)
            }

            VStack(spacing: 8) {
                ForEach(competition.deductionsArray, id: \.self) { deduction in
                    HStack {
                        Text(deduction.performanceStatus.rawValue)
                            .font(.subheadline)

                        if let skill = deduction.skill {
                            Text("• \(skill.name ?? "Skill")")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        } else if let group = deduction.stuntGroup {
                            Text("• \(group.name ?? "Group")")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        } else if let athlete = deduction.athlete {
                            Text("• \(athlete.name ?? "Athlete")")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }

                        Spacer()

                        Text(String(format: "-%.2f", deduction.amount))
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(.red)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .padding()
        .background(AppConfiguration.Colors.secondaryBackground)
        .cornerRadius(AppConfiguration.UI.largeCornerRadius)
    }
}

// MARK: - Preview

#Preview {
    let context = PersistenceController.preview.container.viewContext
    let competition = Competition(context: context)
    competition.id = UUID()
    competition.name = "Spring Championship"
    competition.date = Date()
    competition.location = "Convention Center"

    return CompetitionAnalyticsView(competition: competition)
}
