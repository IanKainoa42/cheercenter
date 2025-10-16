import CoreData
import Foundation
import SwiftUI

struct TeamWorkspaceView: View {
    let team: Team
    @Environment(\.dismiss) private var dismiss
    @StateObject var viewModel: TeamWorkspaceViewModel
    
    @EnvironmentObject var athleteViewModel: AthleteViewModel
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @EnvironmentObject var routineViewModel: RoutineViewModel
    @EnvironmentObject var practiceSessionViewModel: PracticeSessionViewModel
    @EnvironmentObject var skillViewModel: SkillViewModel

    init(team: Team, viewModel: TeamWorkspaceViewModel) {
        self.team = team
        self._viewModel = StateObject(wrappedValue: viewModel)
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

                LazyTab(isLoaded: viewModel.loadedTabs.contains(.athletes)) {
                    TeamAthletesTab(team: team, onSwitchTeam: handleSwitchTeam)
                        .environmentObject(athleteViewModel)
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

                LazyTab(isLoaded: viewModel.loadedTabs.contains(.stunts)) {
                    StuntsTab(
                        team: team,
                        routine: team.routine,
                        onSwitchTeam: handleSwitchTeam
                    )
                    .environmentObject(stuntGroupViewModel)
                    .environmentObject(skillViewModel)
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

                LazyTab(isLoaded: viewModel.loadedTabs.contains(.routine)) {
                    RoutineTab(
                        team: team,
                        routine: team.routine,
                        onSwitchTeam: handleSwitchTeam
                    )
                    .environmentObject(skillViewModel)
                    .environmentObject(routineViewModel)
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

                LazyTab(isLoaded: viewModel.loadedTabs.contains(.practice)) {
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
        .onChange(of: viewModel.selectedTab) { _ in
            viewModel.onTabSelected(viewModel.selectedTab)
        }
    }
}

// MARK: - Preview

#Preview {
    let context = PersistenceController.preview.container.viewContext
    let team = Team(context: context)
    team.id = UUID()
    team.name = "Sample Team"
    team.level = 1
    team.createdDate = Date()
    
    let appState = AppStateManager()
    
    return TeamWorkspaceView(
        team: team,
        viewModel: TeamWorkspaceViewModel(
            athleteViewModel: appState.athleteViewModel,
            stuntGroupViewModel: appState.stuntGroupViewModel,
            onSwitchTeam: { appState.clearSelection() }
        )
    )
        .environment(\.managedObjectContext, context)
        .environmentObject(appState.athleteViewModel)
        .environmentObject(appState.stuntGroupViewModel)
        .environmentObject(appState.routineViewModel)
        .environmentObject(appState.practiceSessionViewModel)
        .environmentObject(appState.skillViewModel)
}
