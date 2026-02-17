import SwiftUI

struct SessionSummaryView: View {
    let totals: PracticeAnalytics.Totals
    let skillSummaries: [PracticeAnalytics.SkillSummary]
    let focus: String?
    let notes: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                StatBlock(
                    label: "Total deduction",
                    value: totals.totalDeduction.formatted(.number.precision(.fractionLength(2))),
                    color: totals.totalDeduction > 0 ? .red : .green
                )

                StatBlock(
                    label: "Skills with issues",
                    value: "\(totals.attempts - Int((totals.hitRate * Double(totals.attempts)).rounded()))",
                    color: totals.hitRate < 1.0 ? .orange : .green
                )

                StatBlock(
                    label: "Major faults",
                    value: "\(totals.majorFaults)",
                    color: totals.majorFaults > 0 ? .red : .primary
                )
            }

            if let focus = focus, !focus.isEmpty {
                Text("Focus: \(focus)")
                    .font(.subheadline)
                    .accessibilityLabel("Focus: \(focus)")
            }

            if let notes = notes, !notes.isEmpty {
                Text(notes)
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .accessibilityLabel("Notes: \(notes)")
            }

            if let toughest = skillSummaries.first, toughest.averageDeduction > 0 {
                Text(
                    "Most problematic skill: \(toughest.skillName) • Avg \(toughest.averageDeduction, format: .number.precision(.fractionLength(2))) deduction"
                )
                .font(.caption)
                .foregroundColor(.orange)
                .accessibilityLabel("Most problematic skill: \(toughest.skillName), Average deduction: \(toughest.averageDeduction.formatted(.number.precision(.fractionLength(2))))")
            } else if totals.totalDeduction == 0 {
                Text("Perfect session! No deductions recorded.")
                    .font(.caption)
                    .foregroundColor(.green)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.largeCornerRadius, style: .continuous)
                .fill(Color.secondary.opacity(0.1))
        )
    }
}

private struct StatBlock: View {
    let label: String
    let value: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
            Text(value)
                .font(.title3.weight(.semibold))
                .foregroundColor(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label): \(value)")
    }
}
