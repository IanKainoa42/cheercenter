import CheerRulesKit
import SwiftUI

struct OverallScoreCard: View {
    let score: RoutineScore
    
    var body: some View {
        VStack(spacing: 12) {
            Text("Overall Routine Score")
                .font(.title2)
                .fontWeight(.bold)
            
            HStack(spacing: 20) {
                VStack {
                    Text("\(String(format: "%.1f", score.totalScore))")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                    Text("Current Score")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Text("out of")
                    .font(.headline)
                    .foregroundColor(.secondary)
                
                VStack {
                    Text("\(String(format: "%.1f", score.maxPossibleScore))")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundColor(.secondary)
                    Text("Maximum")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            // Progress Bar
            ProgressView(value: score.totalScore, total: score.maxPossibleScore)
                .progressViewStyle(LinearProgressViewStyle())
                .scaleEffect(x: 1, y: 2, anchor: .center)
                .accessibilityHidden(true)
            
            Text("\(String(format: "%.1f", score.overallPercentage))% Complete")
                .font(.headline)
                .foregroundColor(score.overallPercentage >= 90 ? AppConfiguration.Colors.success : score.overallPercentage >= 70 ? AppConfiguration.Colors.warning : AppConfiguration.Colors.error)
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue("\(Int(score.overallPercentage)) percent")
        .padding()
        .background(AppConfiguration.Colors.secondaryBackground)
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
    }
}
