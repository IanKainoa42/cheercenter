import CheerRulesKit
import SwiftUI

struct CoachingGuidanceView: View {
    let guidance: [ScoringGuidance]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Coaching Guidance")
                    .font(.title2)
                    .fontWeight(.bold)
                Spacer()
                StatusLegendButton {
                    CoachingPriorityLegendView()
                }
            }
            
            if guidance.isEmpty {
                CompactEmptyStateView(
                    message: "No specific guidance available. Keep building your routine!",
                    systemImage: "lightbulb",
                    style: .plain
                )
            } else {
                ForEach(guidance) { item in
                    GuidanceRow(guidance: item)
                }
            }
        }
        .padding()
        .background(Color.gray.opacity(0.12))
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
    }
}

struct GuidanceRow: View {
    let guidance: ScoringGuidance
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Priority indicator
            Circle()
                .fill(priorityColor)
                .frame(width: 8, height: 8)
                .padding(.top, 6)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(guidance.category)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.secondary)
                
                Text(guidance.message)
                    .font(.body)
                    .fixedSize(horizontal: false, vertical: true)
            }
            
            Spacer()
        }
        .padding()
        .background(Color(.systemBackground).opacity(0.9))
        .cornerRadius(AppConfiguration.UI.smallCornerRadius)
    }
    
    private var priorityColor: Color {
        switch guidance.priority {
        case .high: return .red
        case .medium: return .orange
        case .low: return .green
        }
    }
}
