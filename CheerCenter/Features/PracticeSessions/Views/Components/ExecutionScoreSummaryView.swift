import SwiftUI

struct ExecutionScoreSummaryView: View {
    let scoreSheet: ExecutionScoreSheet

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Execution Score")
                    .font(.title3.weight(.semibold))
                Spacer()
                Text(
                    "\(String(format: "%.1f", scoreSheet.totalExecutionScore)) / \(String(format: "%.1f", scoreSheet.maxTotalScore))"
                )
                .font(.title3.weight(.bold))
            }

            Divider()

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                ForEach(scoreSheet.executionScores) { item in
                    ScoreItem(title: item.title, score: item.score, max: item.maxScore)
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius, style: .continuous)
                .fill(Color.gray.opacity(0.1))
        )
    }
}

private struct ScoreItem: View {
    let title: String
    let score: Double
    let max: Double

    var body: some View {
        VStack(alignment: .leading) {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            Text("\(String(format: "%.1f", score)) / \(String(format: "%.1f", max))")
                .font(.headline)
                .foregroundColor(score == max ? .green : .primary)
        }
    }
}
