import SwiftUI

struct TeamDashboardView: View {
    @StateObject var viewModel: TeamDashboardViewModel
    @EnvironmentObject var yodeckManager: YodeckManager

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Team Stats Row
                TeamStatsView(
                    hitStreak: viewModel.currentHitStreak,
                    runThroughsLast7Days: viewModel.runThroughsLast7Days,
                    hitPercentage: viewModel.hitPercentage,
                    totalDeductions: viewModel.totalDeductions,
                    skillsThrown: viewModel.skillsThrown,
                    skillsHit: viewModel.skillsHit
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

                // Most Deducted Skills (Competitions)
                MostDeductedSkillsCard(stats: viewModel.mostDeductedSkills)

                // Leaderboard Section

                // Leaderboard Section
                VStack(spacing: 20) {
                    LeaderboardCard(
                        title: "Top Hit Rates",
                        icon: "star.fill",
                        athletes: viewModel.topHitRateAthletes,
                        emptyMessage: "No data available",
                        color: .green,
                        onBroadcast: {
                            Task {
                                let html = YodeckHTMLBuilder.buildLeaderboardHTML(
                                    title: "Top Hit Rates", stats: viewModel.topHitRateAthletes)
                                await yodeckManager.pushContent(html)
                            }
                        }
                    )

                    LeaderboardCard(
                        title: "Top Workloads",
                        icon: "dumbbell.fill",
                        athletes: viewModel.hardestWorkerAthletes,
                        emptyMessage: "No data available",
                        color: .blue,
                        onBroadcast: {
                            Task {
                                let html = YodeckHTMLBuilder.buildLeaderboardHTML(
                                    title: "Top Workloads", stats: viewModel.hardestWorkerAthletes)
                                await yodeckManager.pushContent(html)
                            }
                        }
                    )

                    LeaderboardCard(
                        title: "Lightest Workloads",
                        icon: "balloon.fill",
                        athletes: viewModel.lowestWorkloadAthletes,
                        emptyMessage: "No data available",
                        color: .teal,
                        onBroadcast: {
                            Task {
                                let html = YodeckHTMLBuilder.buildLeaderboardHTML(
                                    title: "Lightest Workloads",
                                    stats: viewModel.lowestWorkloadAthletes)
                                await yodeckManager.pushContent(html)
                            }
                        }
                    )

                    if !viewModel.lowestHitRateAthletes.isEmpty {
                        LeaderboardCard(
                            title: "Areas for Improvement",
                            icon: "exclamationmark.triangle.fill",
                            athletes: viewModel.lowestHitRateAthletes,
                            emptyMessage: "Great job! No significant improvement areas detected.",
                            color: .orange,
                            onBroadcast: {
                                Task {
                                    let html = YodeckHTMLBuilder.buildLeaderboardHTML(
                                        title: "Areas for Improvement",
                                        stats: viewModel.lowestHitRateAthletes)
                                    await yodeckManager.pushContent(html)
                                }
                            }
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
