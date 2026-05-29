import SwiftUI

struct TickerHelpView: View {
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            List {
                SwiftUI.Section(header: Text("Categories")) {
                    helpRow(
                        abbr: "STNT", title: "Stunts",
                        description: "Building skills involving groups of athletes")
                    helpRow(
                        abbr: "PYR", title: "Pyramid",
                        description: "Connected stunts and structures")
                    helpRow(
                        abbr: "STUM", title: "Standing Tumbling",
                        description: "Tumbling skills initiated from a standing position")
                    helpRow(
                        abbr: "RTUM", title: "Running Tumbling",
                        description: "Tumbling skills initiated from a running approach")
                    helpRow(
                        abbr: "TOSS", title: "Tosses",
                        description: "High-flying skills where a top person is thrown")
                    helpRow(abbr: "JMP", title: "Jumps", description: "Team jump sequences")
                }

                SwiftUI.Section(header: Text("Metrics")) {
                    helpRow(
                        abbr: "DIFF", title: "Difficulty",
                        description: "Score range determined by skill difficulty")
                    helpRow(
                        abbr: "DOD", title: "Degree of Difficulty",
                        description: "Bonus points for advanced variations")
                    helpRow(
                        abbr: "MP", title: "Max Participation",
                        description: "Bonus for having high athlete participation")
                }
            }
            .navigationTitle("Scoring Legend")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
        }
    }

    private func helpRow(abbr: String, title: String, description: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(abbr)
                    .font(.system(.subheadline, design: .monospaced))
                    .fontWeight(.bold)
                    .foregroundColor(AppConfiguration.Colors.primary)
                    .frame(width: 50, alignment: .leading)

                Text(title)
                    .font(.headline)
            }

            Text(description)
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.leading, 50)
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    TickerHelpView()
}
