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
                ScoreItem(title: "Stunts", score: scoreSheet.stuntScore, max: 4.0)
                ScoreItem(title: "Pyramids", score: scoreSheet.pyramidScore, max: 4.0)
                ScoreItem(title: "Tosses", score: scoreSheet.tossScore, max: 2.0)
                ScoreItem(title: "Jumps", score: scoreSheet.jumpScore, max: 2.0)
                ScoreItem(title: "Standing Tumble", score: scoreSheet.standingTumbleScore, max: 4.0)
                ScoreItem(title: "Running Tumble", score: scoreSheet.runningTumbleScore, max: 4.0)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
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
