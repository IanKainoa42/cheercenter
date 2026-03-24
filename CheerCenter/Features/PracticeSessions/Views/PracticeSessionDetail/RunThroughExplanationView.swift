import CheerRulesKit
import SwiftUI

struct RunThroughExplanationView: View {
    @State private var showingLegend = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Practice Session Recording")
                .font(.headline)
            Text("This session assumes all skills were hit successfully. Only record deductions for skills that had issues. If no deduction is recorded, the skill is considered a hit.")
                .font(.caption)
                .foregroundColor(.secondary)
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius, style: .continuous)
                    .fill(AppConfiguration.Colors.info.opacity(0.1))
            )

            if showingLegend {
                PerformanceStatusLegendView()
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
    }

