import SwiftUI
import CoreData

struct RedesignedRootView: View {
    @Environment(\.teamContext) private var teamManager

    var body: some View {
        Group {
            if teamManager.selectedTeam != nil {
                TabView {
                    NavigationStack {
                        homeTab
                    }
                    .tabItem { Label("Home", systemImage: "chart.bar.fill") }

                    NavigationStack {
                        routineTab
                    }
                    .tabItem { Label("Routine", systemImage: "list.clipboard.fill") }

                    NavigationStack {
                        teamTab
                    }
                    .tabItem { Label("Team", systemImage: "person.3.fill") }

                    NavigationStack {
                        Text("Stats — Coming Soon")
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(RedesignColors.background)
                            .navigationTitle("Stats")
                            .navigationBarTitleDisplayMode(.inline)
                    }
                    .tabItem { Label("Stats", systemImage: "chart.line.uptrend.xyaxis") }
                }
                .tint(RedesignColors.stunts)
            } else {
                TeamPickerView()
            }
        }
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
        }
    }
}
