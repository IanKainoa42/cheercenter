import SwiftUI

struct PracticeOverviewCard: View {
    let totals: PracticeAnalytics.Totals
    let sessionCount: Int
    let topSkillIssues: [PracticeAnalytics.SkillSummary]
    let athleteLoads: [PracticeAnalytics.AthleteSummary]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            headerSection
            Divider()
            contentSection
            Divider()
            teamStatusSection
        }
        .padding()
        .background(cardBackground)
    }

    // MARK: - Subviews

    private var headerSection: some View {
        HStack {
            deductionColumn
            Spacer()
            hitRateColumn
            Spacer()
            runThrusColumn
        }
    }

    private var deductionColumn: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Total Deductions")
                .font(.caption)
                .foregroundColor(.secondary)
            Text(totals.totalDeduction, format: .number.precision(.fractionLength(2)))
                .font(.title2.weight(.semibold))
                .foregroundColor(
                    AppConfiguration.Performance.color(forDeduction: totals.totalDeduction))
        }
    }

    private var hitRateColumn: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Hit Rate")
                .font(.caption)
                .foregroundColor(.secondary)
            Text(totals.hitRate, format: .percent.precision(.fractionLength(0)))
                .font(.title2.weight(.semibold))
                .foregroundColor(AppConfiguration.Performance.color(forHitRate: totals.hitRate))
            Text("\(totals.attempts) attempts")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
    }

    private var majorFaultsColumn: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Major Faults")
                .font(.caption)
                .foregroundColor(.secondary)
            Text("\(totals.majorFaults)")
                .font(.title2.weight(.semibold))
                .foregroundColor(
                    AppConfiguration.Performance.color(forMajorFaults: totals.majorFaults))
        }
    }

    private var runThrusColumn: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Sessions")
                .font(.caption)
                .foregroundColor(.secondary)
            Text("\(sessionCount)")
                .font(.title2.weight(.semibold))
        }
    }

    private var contentSection: some View {
        HStack(alignment: .top, spacing: 16) {
            problemSkillsColumn
            performanceIssuesColumn
        }
    }

    private var problemSkillsColumn: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Problem skills")
                .font(.footnote.weight(.semibold))
                .foregroundColor(.secondary)

            if topSkillIssues.isEmpty {
                Text("All skills clean")
                    .font(.caption)
                    .foregroundColor(AppConfiguration.Performance.perfectColor)
            } else {
                ForEach(topSkillIssues) { summary in
                    skillIssueRow(summary)
                }
            }
        }
    }

    private var performanceIssuesColumn: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Performance issues")
                .font(.footnote.weight(.semibold))
                .foregroundColor(.secondary)

            VStack(alignment: .leading, spacing: 4) {
                performanceIssueRow(
                    "No-throws:", value: "\(totals.notAttempted)",
                    color: totals.notAttempted > 0
                        ? AppConfiguration.Performance.issueColor
                        : AppConfiguration.Performance.perfectColor)
                performanceIssueRow(
                    "Major faults:", value: "\(totals.majorFaults)",
                    color: AppConfiguration.Performance.color(forMajorFaults: totals.majorFaults))
            }
        }
    }

    private var teamStatusSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Team status")
                .font(.footnote.weight(.semibold))
                .foregroundColor(.secondary)

            VStack(alignment: .leading, spacing: 4) {
                teamStatusRow("Absences:", value: "0", color: AppConfiguration.Performance.perfectColor)
                teamStatusRow("Injuries:", value: "0", color: AppConfiguration.Performance.perfectColor)
            }

            Text("Note: Absence and injury tracking features are planned for future release")
                .font(.caption2)
                .foregroundColor(.secondary)
                .italic()
        }
    }

    // MARK: - Helper Views

    private func skillIssueRow(_ summary: PracticeAnalytics.SkillSummary) -> some View {
        HStack {
            Text(summary.skillName)
                .font(.caption)
                .lineLimit(1)
            Spacer()

            HStack(spacing: 4) {
                Text(summary.hitRate, format: .percent.precision(.fractionLength(0)))
                    .font(.caption.weight(.medium))
                    .foregroundColor(
                        AppConfiguration.Performance.color(forHitRate: summary.hitRate))

                Text("(\(summary.attempts))")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
    }

    private func performanceIssueRow(_ label: String, value: String, color: Color) -> some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.caption)
                .foregroundColor(color)
        }
    }

    private func teamStatusRow(_ label: String, value: String, color: Color) -> some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.caption)
                .foregroundColor(color)
        }
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: AppConfiguration.UI.largeCornerRadius, style: .continuous)
            .fill(Color.secondary.opacity(0.1))
    }
}

// MARK: - Preview

#Preview {
    let sampleTotals = PracticeAnalytics.Totals(
        attempts: 25,
        totalDeduction: 2.5,
        majorFaults: 3,
        hitRate: 0.88,
        averageDeduction: 0.1,
        notAttempted: 2
    )

    let sampleSkillIssues = [
        PracticeAnalytics.SkillSummary(
            skillName: "Standing Tuck",
            attempts: 5,
            totalDeduction: 1.0,
            majorFaults: 1,
            averageDeduction: 0.2,
            hitRate: 0.6,
            severity: 0.3
        ),
    ]

    return PracticeOverviewCard(  // Return the view
        totals: sampleTotals,
        sessionCount: 8,
        topSkillIssues: sampleSkillIssues,
        athleteLoads: []
    )
    .padding()
}
