import CheerRulesKit
import SwiftUI

struct CompactScoreSummary: View {
    let score: RoutineScore
    
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text("Overall Score")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
                
                Text("\(String(format: "%.1f", score.totalScore))/\(String(format: "%.1f", score.maxPossibleScore))")
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(score.overallPercentage >= 90 ? AppConfiguration.Colors.success : score.overallPercentage >= 70 ? AppConfiguration.Colors.warning : AppConfiguration.Colors.error)
            }
            
            // Progress Bar
            ProgressView(value: score.totalScore, total: score.maxPossibleScore)
                .progressViewStyle(LinearProgressViewStyle())
                .scaleEffect(x: 1, y: 1.5, anchor: .center)
                .accessibilityHidden(true)
            
            Text("\(String(format: "%.1f", score.overallPercentage))% Complete")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue("\(Int(score.overallPercentage)) percent")
        .padding()
        .background(AppConfiguration.Colors.secondaryBackground)
        .cornerRadius(AppConfiguration.UI.smallCornerRadius)
    }
}
