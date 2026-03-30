import SwiftUI

// MARK: - Competition Analytics View

/// Main analytics dashboard for a competition
struct CompetitionAnalyticsView: View {
    let competition: Competition

    var body: some View {
        // ⚡ Bolt: Cache array sorts and O(N) traversals in local constants per render pass
        let scoreSheets = competition.scoreSheetsArray
        let deductions = competition.deductionsArray

        let analyticsData = CompetitionAnalytics.analyzeScores(scoreSheets)
        let groupedProficiency = CompetitionAnalytics.calculateGroupProficiency(analyticsData)
        let priorityTargets = CompetitionAnalytics.priorityTargets(analyticsData)

        // ⚡ Bolt: Consolidate multiple O(N) reductions into a single pass
        let (totalPossible, totalEarned) = scoreSheets.reduce(into: (0.0, 0.0)) { totals, sheet in
            totals.0 += sheet.maxScore
            totals.1 += sheet.finalScore
        }

        let totalDeductions = deductions.reduce(0) { $0 + $1.amount }

        let efficiency = totalPossible > 0 ? ((totalEarned - totalDeductions) / totalPossible) * 100 : 0

        ScrollView {
            VStack(spacing: 20) {
                // Header with competition info and totals
                headerSection

                // Summary cards
                summaryCards(totalPossible: totalPossible, totalEarned: totalEarned, totalDeductions: totalDeductions, efficiency: efficiency)

                // Gap Analysis
                gapAnalysisSection(analyticsData: analyticsData)

                // Two-column layout for proficiency and priority
                HStack(alignment: .top, spacing: 16) {
                    proficiencySection(groupedProficiency: groupedProficiency)
                    priorityTargetsSection(priorityTargets: priorityTargets)
                }

                // Deductions summary
                if !deductions.isEmpty {
                    deductionsSummary(totalDeductions: totalDeductions, deductions: deductions)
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

    private func summaryCards(totalPossible: Double, totalEarned: Double, totalDeductions: Double, efficiency: Double) -> some View {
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

    private func gapAnalysisSection(analyticsData: [ScoreAnalyticsItem]) -> some View {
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

    private func proficiencySection(groupedProficiency: [GroupProficiency]) -> some View {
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

    private func priorityTargetsSection(priorityTargets: [ScoreAnalyticsItem]) -> some View {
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

    private func deductionsSummary(totalDeductions: Double, deductions: [CompetitionDeduction]) -> some View {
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
                ForEach(deductions, id: \.self) { deduction in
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
