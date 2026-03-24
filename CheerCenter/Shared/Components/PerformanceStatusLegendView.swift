import CheerRulesKit
import SwiftUI

struct PerformanceStatusLegendView: View {
    @Environment(\.dismiss) private var dismiss

    // Optional title to support both embedded and sheet usage
    var title: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let title = title {
                HStack {
                    Text(title)
                        .font(.headline)
                    Spacer()
                    Button("Close") {
                        dismiss()
                    }
                    .font(.body)
                }
                .padding(.bottom, 8)
            }

            Text("Skill Status Indicators")
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(.secondary)
                .accessibilityAddTraits(.isHeader)

            VStack(alignment: .leading, spacing: 12) {
                legendRow(color: .green, label: "Hit / Clean", description: "Skill executed correctly with no deductions")
                legendRow(color: .yellow, label: "Minor Issue / Warning", description: "Athlete fall, minor execution error, or warning")
                legendRow(color: .orange, label: "Major Issue / Fault", description: "Building bobble, major execution error, or multiple issues")
                legendRow(color: .red, label: "Fall / Critical", description: "Building fall, major fall, or significant deduction")
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                .fill(Color(UIColor.secondarySystemBackground))
        )
    }

    private func legendRow(color: Color, label: String, description: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Circle()
                .fill(color)
                .frame(width: 12, height: 12)
                .padding(.top, 4)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)

                Text(description)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label): \(description)")
    }
}

#Preview {
    PerformanceStatusLegendView(title: "Legend")
        .padding()
}
