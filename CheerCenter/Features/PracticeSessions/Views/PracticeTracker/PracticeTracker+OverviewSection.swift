import SwiftUI

struct PracticeTrackerOverviewSection: View {
    let isCalculating: Bool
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
        LoadingStateView(message: "Calculating analytics...", scale: 0.8)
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
        isCalculating: false,
        totals: sampleTotals,
        sessionCount: 8,
        topSkillIssues: [],
        athleteLoads: []
    )
    .padding()
}
