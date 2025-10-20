import SwiftUI

struct AddPracticeSessionViewScoringPreview: View {
    let score: RoutineScore?
    let guidance: [ScoringGuidance]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Routine Scoring")
                .font(.headline)
            
            if let score {
                HStack {
                    VStack(alignment: .leading) {
                        Text("Current Score")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Text("\(score.totalScore, specifier: "%.1f")")
                            .font(.title2)
                            .fontWeight(.bold)
                    }
                    
                    Spacer()
                    
                    VStack(alignment: .trailing) {
                        Text("Percentage")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Text("\(score.overallPercentage, specifier: "%.1f")%")
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundColor(score.overallPercentage >= 80 ? .green : score.overallPercentage >= 60 ? .orange : .red)
                    }
                }
                
                if !guidance.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Coaching Focus")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        ForEach(guidance, id: \.category) { item in
                            Text(item.message)
                                .font(.caption)
                                .padding(.vertical, 2)
                        }
                        .font(.body)
                        .padding()
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(8)
                    }
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(UIColor.secondarySystemBackground))
        )
    }
}

#Preview("Scoring Preview") {
    let sample = RoutineScore(
        standingTumbling: CategoryScore(difficulty: 2.5, degreeOfDifficulty: 0.5, maxDifficulty: 3.0, maxDegreeOfDifficulty: 1.0),
        runningTumbling: CategoryScore(difficulty: 2.0, degreeOfDifficulty: 0.3, maxDifficulty: 3.0, maxDegreeOfDifficulty: 1.0),
        stunts: CategoryScore(difficulty: 3.5, degreeOfDifficulty: 0.7, maxDifficulty: 4.5, maxDegreeOfDifficulty: 1.5),
        tosses: CategoryScore(difficulty: 1.5, degreeOfDifficulty: 0.2, maxDifficulty: 2.5, maxDegreeOfDifficulty: 0.5),
        jumps: CategoryScore(difficulty: 1.0, degreeOfDifficulty: 0.1, maxDifficulty: 2.0, maxDegreeOfDifficulty: 0.5),
        pyramid: CategoryScore(difficulty: 2.0, degreeOfDifficulty: 0.3, maxDifficulty: 3.0, maxDegreeOfDifficulty: 1.0)
    )
    let guide = [ScoringGuidance(category: "Standing Tumbling", message: "Increase level passes to MOST", priority: .high)]
    AddPracticeSessionViewScoringPreview(score: sample, guidance: guide)
        .padding()
}
