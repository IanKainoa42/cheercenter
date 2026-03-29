import SwiftUI

struct RedesignedRootView: View {
    @Environment(\.teamContext) private var teamManager

    var body: some View {
        TabView {
            homeTab
                .tabItem { Label("Home", systemImage: "chart.bar.fill") }

            routineTab
                .tabItem { Label("Routine", systemImage: "list.clipboard.fill") }

            teamTab
                .tabItem { Label("Team", systemImage: "person.3.fill") }

            Text("Stats — Coming Soon")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(RedesignColors.background)
                .tabItem { Label("Stats", systemImage: "chart.line.uptrend.xyaxis") }
        }
        .tint(RedesignColors.stunts)
        .preferredColorScheme(.dark)
    }

    @ViewBuilder
    private var homeTab: some View {
        if let team = teamManager.selectedTeam {
            HomeDashboardView(
                viewModel: HomeDashboardViewModel(
                    team: team,
                    runThruService: RunThruService(context: DependencyContainer.shared.coreDataService.context),
                    scoringEngine: RoutineScoringEngine()
                )
            )
        } else {
            Text("Select a team to view the dashboard")
                .font(.system(size: 15))
                .foregroundColor(RedesignColors.textSecondary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(RedesignColors.background)
        }
    }

    @ViewBuilder
    private var routineTab: some View {
        if let team = teamManager.selectedTeam {
            RoutineScorecardView(
                viewModel: RoutineScorecardViewModel(
                    team: team,
                    scoringEngine: RoutineScoringEngine()
                )
            )
        } else {
            Text("Select a team to view the routine scorecard")
                .font(.system(size: 15))
                .foregroundColor(RedesignColors.textSecondary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(RedesignColors.background)
        }
    }

    @ViewBuilder
    private var teamTab: some View {
        if let team = teamManager.selectedTeam {
            TeamRosterView(
                viewModel: TeamRosterViewModel(
                    team: team,
                    athleteService: DependencyContainer.shared.athleteCRUDService
                )
            )
        } else {
            Text("Select a team to view the roster")
                .font(.system(size: 15))
                .foregroundColor(RedesignColors.textSecondary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(RedesignColors.background)
        }
    }
}
