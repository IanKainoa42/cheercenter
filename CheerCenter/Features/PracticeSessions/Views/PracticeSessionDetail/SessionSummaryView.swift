import SwiftUI

struct SessionSummaryView: View {
    let totals: PracticeAnalytics.Totals
    let skillSummaries: [PracticeAnalytics.SkillSummary]
    let focus: String?
    let notes: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Total deduction")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(totals.totalDeduction, format: .number.precision(.fractionLength(2)))
                        .font(.title.weight(.semibold))
                        .foregroundColor(totals.totalDeduction > 0 ? .red : .green)
                }
                Spacer()
                VStack(alignment: .leading, spacing: 4) {
                    Text("Skills with issues")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(totals.attempts - Int(totals.hitRate * Double(totals.attempts)))")
                        .font(.title3.weight(.semibold))
                        .foregroundColor(totals.hitRate < 1.0 ? .orange : .green)
                }
                Spacer()
                VStack(alignment: .leading, spacing: 4) {
                    Text("Major faults")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(totals.majorFaults)")
                        .font(.title3.weight(.semibold))
                        .foregroundColor(totals.majorFaults > 0 ? .red : .primary)
                }
            }

            if let focus = focus, !focus.isEmpty {
                Text("Focus: \(focus)")
                    .font(.subheadline)
            }

            if let notes = notes, !notes.isEmpty {
                Text(notes)
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }

            if let toughest = skillSummaries.first, toughest.averageDeduction > 0 {
                Text("Most problematic skill: \(toughest.skillName) • Avg \(toughest.averageDeduction, format: .number.precision(.fractionLength(2))) deduction")
                    .font(.caption)
                    .foregroundColor(.orange)
            } else if totals.totalDeduction == 0 {
                Text("Perfect run-thru! No deductions recorded.")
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
