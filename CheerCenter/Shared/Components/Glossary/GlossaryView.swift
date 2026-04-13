import SwiftUI

struct GlossaryView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                SwiftUI.Section {
                    ForEach(GlossaryData.categories) { entry in
                        GlossaryRow(entry: entry, color: AppConfiguration.Colors.primary)
                    }
                } header: {
                    Text("Routine Categories")
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(.secondary)
                } footer: {
                    Text("These represent different sections of a cheerleading routine.")
                        .font(.caption)
                }

                SwiftUI.Section {
                    ForEach(GlossaryData.metrics) { entry in
                        GlossaryRow(entry: entry, color: .orange)
                    }
                } header: {
                    Text("Scoring Metrics")
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(.secondary)
                } footer: {
                    Text("These metrics determine how scores are calculated within each category.")
                        .font(.caption)
                }
            }
            .navigationTitle("Score Explanations")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") {
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
        }
    }
}

private struct GlossaryRow: View {
    let entry: GlossaryEntry
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: AppConfiguration.UI.smallPadding) {
            HStack {
                Text(entry.abbreviation)
                    .font(.system(.headline, design: .monospaced))
                    .fontWeight(.bold)
                    .foregroundColor(color)
                    .frame(width: 70, alignment: .leading)

                Text(entry.title)
                    .font(.headline)
                    .foregroundColor(AppConfiguration.Colors.text)
            }

            Text(entry.description)
                .font(.subheadline)
                .foregroundColor(AppConfiguration.Colors.secondaryText)
                .padding(.leading, 70) // Align with title
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, AppConfiguration.UI.smallPadding)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(entry.abbreviation): \(entry.title)")
        .accessibilityValue(entry.description)
    }
}

/// A small help button that presents the GlossaryView as a sheet.
/// Use near abbreviation displays (score bars, tickers, category breakdowns).
struct GlossaryHelpButton: View {
    @Binding var isPresented: Bool

    var body: some View {
        Button {
            isPresented = true
        } label: {
            Image(systemName: "questionmark.circle")
                .font(.body)
                .foregroundColor(.secondary)
        }
        .accessibilityLabel("Scoring abbreviation guide")
        .accessibilityHint("Shows explanations for scoring categories and abbreviations")
    }
}

#Preview {
    GlossaryView()
}
