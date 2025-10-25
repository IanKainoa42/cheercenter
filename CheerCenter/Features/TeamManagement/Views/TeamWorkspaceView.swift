import CoreData
import SwiftUI

struct TeamWorkspaceView: View {
    let team: Team
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var viewModel: TeamWorkspaceViewModel

    init(team: Team, viewModel: TeamWorkspaceViewModel) {
        self.team = team
        self.viewModel = viewModel
    }

    private func handleSwitchTeam() {
        viewModel.handleSwitchTeam(dismiss: dismiss)
    }

    var body: some View {
        ZStack {
            TabView(selection: $viewModel.selectedTab) {
                TeamOverviewTab(
                    team: team,
                    athleteCount: viewModel.teamDataService.athleteCount,
                    sessionCount: viewModel.teamDataService.sessionCount,
                    onSwitchTeam: handleSwitchTeam
                )
                .tabItem {
                    Image(systemName: "house.fill")
                    Text("Overview")
                }
                .tag(TeamTab.overview)
                .accessibilityLabel("Team Overview")
                .accessibilityHint("View team details and summary")

                LazyTabView(selection: $viewModel.selectedTab, tag: .athletes) {
                    TeamAthletesTab(team: team, onSwitchTeam: handleSwitchTeam)
                        .environmentObject(viewModel.athleteViewModel)
                } placeholder: {
                    TabLoadingPlaceholder(title: "Athletes")
                }
                .tabItem {
                    Image(systemName: "person.3")
                    Text("Athletes")
                }
                .tag(TeamTab.athletes)
                .accessibilityLabel("Team Athletes")
                .accessibilityHint("View and manage team athletes")

                LazyTabView(selection: $viewModel.selectedTab, tag: .stunts) {
                    StuntsTab(
                        team: team,
                        routine: team.routine,
                        onSwitchTeam: { viewModel.selectedTab = .routine },
                        skillViewModel: viewModel.skillViewModel
                    )
                    .environmentObject(viewModel.stuntGroupViewModel)
                    .environmentObject(viewModel.skillViewModel)
                } placeholder: {
                    TabLoadingPlaceholder(title: "Stunts")
                }
                .tabItem {
                    Image(systemName: "person.3.fill")
                    Text("Stunts")
                }
                .tag(TeamTab.stunts)
                .accessibilityLabel("Stunts & Groups")
                .accessibilityHint("Manage stunt groups and stunt skills")

                LazyTabView(selection: $viewModel.selectedTab, tag: .routine) {
                    RoutineTab(
                        team: team,
                        routine: team.routine,
                        onSwitchTeam: handleSwitchTeam
                    )
                    .environmentObject(viewModel.skillViewModel)
                    .environmentObject(viewModel.routineViewModel)
                } placeholder: {
                    TabLoadingPlaceholder(title: "Routine")
                }
                .tabItem {
                    Image(systemName: "list.bullet.rectangle")
                    Text("Routine")
                }
                .tag(TeamTab.routine)
                .accessibilityLabel("Team Routine")
                .accessibilityHint("View and edit team routine")

                LazyTabView(selection: $viewModel.selectedTab, tag: .practice) {
                    PracticeTrackerView(team: team, onSwitchTeam: handleSwitchTeam)
                } placeholder: {
                    TabLoadingPlaceholder(title: "Run-thrus")
                }
                .tabItem {
                    Image(systemName: "chart.bar.doc.horizontal")
                    Text("Run-thrus")
                }
                .tag(TeamTab.practice)
                .accessibilityLabel("Practice Sessions")
                .accessibilityHint("View and track practice sessions")
            }

            if let message = viewModel.loadingMessage {
                LoadingOverlayView(message: message)
            }
        }
        .navigationTitle(team.name ?? "Team")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Switch Team") {
                    handleSwitchTeam()
                }
            }
        }
        .onAppear {
            viewModel.onViewAppear(team: team)
        }
    }
}

// MARK: - Preview

#Preview {
    TeamWorkspaceViewPreview()
}

struct TeamWorkspaceViewPreview: View {
    var body: some View {
        let context = PersistenceController.preview.container.viewContext
        let team = Team(context: context)
        team.id = UUID()
        team.name = "Sample Team"
        team.level = 1
        team.createdDate = Date()
        
        let appState = AppStateManager.shared // Use shared instance
        
        return TeamWorkspaceView(
            team: team,
            viewModel: TeamWorkspaceViewModel(
                athleteViewModel: appState.athleteViewModel,
                stuntGroupViewModel: appState.stuntGroupViewModel,
                skillViewModel: appState.skillViewModel,
                routineViewModel: appState.routineViewModel,
                onSwitchTeam: { appState.clearSelection() }
            )
        )
            .environment(\.managedObjectContext, context)
    }
}
