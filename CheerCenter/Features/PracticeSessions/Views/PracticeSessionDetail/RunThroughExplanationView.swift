import SwiftUI

struct RunThroughExplanationView: View {
    @State private var showingLegend = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Run-thru Recording")
                        .font(.headline)
                    Spacer()
                    Button(action: { withAnimation { showingLegend.toggle() } }) {
                        HStack(spacing: 4) {
                            Text(showingLegend ? "Hide Legend" : "Show Legend")
                            Image(systemName: "info.circle")
                        }
                        .font(.caption)
                    }
                }

                Text(
                    "This run-thru assumes all skills were hit successfully. Only record deductions for skills that had issues. If no deduction is recorded, the skill is considered a hit."
                )
                .font(.caption)
                .foregroundColor(.secondary)
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.blue.opacity(0.1))
            )

            if showingLegend {
                PerformanceStatusLegendView()
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
    }
}
