import SwiftUI

struct TeamDashboardView: View {
    @StateObject var viewModel: TeamDashboardViewModel

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Team Stats Row
                TeamStatsView(
                    hitStreak: viewModel.currentHitStreak,
                    runThroughsLast7Days: viewModel.runThroughsLast7Days
                )

                // Competition Card
                CompetitionStatsView(
                    upcomingCompetition: viewModel.upcomingCompetition,
                    daysUntil: viewModel.daysUntilCompetition
                )

                // Statistical Probability
                ProbabilityCard(probability: viewModel.teamHitProbability)

                // Routine Composition
                RoutineCompositionCard(skillCounts: viewModel.skillCounts)

                // Advanced Stats (ESPN Style)
                CategoryStatsView(stats: viewModel.categoryStats)

                // Risk Analysis
                ProblematicSkillsCard(skills: viewModel.problematicSkills)

                // Leaderboard Section

                // Leaderboard Section
                VStack(spacing: 20) {
                    LeaderboardCard(
                        title: "Top Hit Rates",
                        icon: "star.fill",
                        athletes: viewModel.topHitRateAthletes,
                        emptyMessage: "No data available",
                        color: .green
                    )

                    LeaderboardCard(
                        title: "Top Workloads",
                        icon: "dumbbell.fill",
                        athletes: viewModel.hardestWorkerAthletes,
                        emptyMessage: "No data available",
                        color: .blue
                    )

                    if !viewModel.lowestHitRateAthletes.isEmpty {
                        LeaderboardCard(
                            title: "Areas for Improvement",
                            icon: "exclamationmark.triangle.fill",
                            athletes: viewModel.lowestHitRateAthletes,
                            emptyMessage: "Great job! No significant improvement areas detected.",
                            color: .orange
                        )
                    }
                }

            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))  // Use standard background
        .onAppear {
            viewModel.refreshData()
        }
    }
}
