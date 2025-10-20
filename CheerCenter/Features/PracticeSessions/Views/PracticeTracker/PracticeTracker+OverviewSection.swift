import SwiftUI

struct PracticeTrackerOverviewSection: View {
    @Binding var isCalculating: Bool
    let totals: PracticeAnalytics.Totals
    let sessionCount: Int
    let topSkillIssues: [PracticeAnalytics.SkillSummary]
    let athleteLoads: [PracticeAnalytics.AthleteSummary]
    
    var body: some View {
        Group {
            if isCalculating {
                calculatingView
            } else {
                overviewCard
            }
        }
    }
    
    // MARK: - Subviews
    
    private var calculatingView: some View {
        HStack {
            ProgressView()
                .scaleEffect(0.8)
            Text("Calculating analytics...")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .listRowSeparator(.hidden)
    }
    
    private var overviewCard: some View {
        PracticeOverviewCard(
            totals: totals,
            sessionCount: sessionCount,
            topSkillIssues: topSkillIssues,
            athleteLoads: athleteLoads
        )
        .listRowSeparator(.hidden)
    }
}

// MARK: - Preview

#Preview {
    let sampleTotals = PracticeAnalytics.Totals(
        attempts: 25,
        totalDeduction: 2.5,
        majorFaults: 3,
        hitRate: 0.88,
        averageDeduction: 0.1,
        notAttempted: 2
    )
    
    return PracticeTrackerOverviewSection(
        isCalculating: .constant(false),
        totals: sampleTotals,
        sessionCount: 8,
        topSkillIssues: [],
        athleteLoads: []
    )
    .padding()
}
