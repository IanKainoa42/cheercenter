import CheerRulesKit
import SwiftUI

struct TeamDashboardView: View {
    @EnvironmentObject var workspaceViewModel: TeamWorkspaceViewModel
    @StateObject var viewModel: TeamDashboardViewModel
    var score: RoutineScore?
    var onAddCompetition: (() -> Void)?
    var onStartPractice: (() -> Void)?
    var onGoToRoutine: (() -> Void)?

    var body: some View {
        ScrollView {
            VStack(spacing: AppConfiguration.UI.mediumPadding) {
                // Team Header with Level Badge
                TeamHeaderSection(team: viewModel.team, score: score)

                // Quick Actions
                QuickActionsSection(team: viewModel.team, workspaceViewModel: workspaceViewModel)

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
                    daysUntil: viewModel.daysUntilCompetition,
                    onAddCompetition: onAddCompetition
                )

                // Statistical Probability
                ProbabilityCard(
                    probability: viewModel.teamHitProbability,
                    skillsTracked: viewModel.skillsWithPerformanceData,
                    onStartPractice: onStartPractice
                )

                // Routine Composition
                RoutineCompositionCard(
                    skillCounts: viewModel.skillCounts,
                    onGoToRoutine: onGoToRoutine
                )

                // Advanced Stats (ESPN Style)
                CategoryStatsView(
                    stats: viewModel.categoryStats,
                    onStartPractice: onStartPractice
                )

                // Risk Analysis
                ProblematicSkillsCard(skills: viewModel.problematicSkills)

                // Most Deducted Skills (Competitions)
                MostDeductedSkillsCard(stats: viewModel.mostDeductedSkills)

                // Leaderboard Section
                VStack(spacing: AppConfiguration.UI.mediumPadding) {
                    LeaderboardCard(
                        title: "Top Hit Rates",
                        icon: "star.fill",
                        athletes: viewModel.topHitRateAthletes,
                        emptyMessage: "No data available",
                        color: AppConfiguration.Colors.info
                    )

                    LeaderboardCard(
                        title: "Top Workloads",
                        icon: "dumbbell.fill",
                        athletes: viewModel.hardestWorkerAthletes,
                        emptyMessage: "No data available",
                        color: AppConfiguration.Colors.primary
                    )

                    LeaderboardCard(
                        title: "Lightest Workloads",
                        icon: "balloon.fill",
                        athletes: viewModel.lowestWorkloadAthletes,
                        emptyMessage: "No data available",
                        color: AppConfiguration.Colors.info
                    )

                    if !viewModel.lowestHitRateAthletes.isEmpty {
                        LeaderboardCard(
                            title: "Areas for Improvement",
                            icon: "exclamationmark.triangle.fill",
                            athletes: viewModel.lowestHitRateAthletes,
                            emptyMessage: "Great job! No significant improvement areas detected.",
                            color: AppConfiguration.Performance.issueColor
                        )
                    }
                }
            }
            .padding(AppConfiguration.UI.cardPadding)
        }
        .background(Color.adaptiveGroupedBackground)
        .onAppear {
            viewModel.refreshData()
        }
    }
}

extension Color {
    fileprivate static var adaptiveGroupedBackground: Color {
        #if os(iOS)
            return AppConfiguration.Colors.secondaryBackground
        #else
            return Color.gray.opacity(0.1)
        #endif
    }
}
