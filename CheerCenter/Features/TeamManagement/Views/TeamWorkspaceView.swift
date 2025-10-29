import SwiftUI

struct TeamWorkspaceView: View {
    let team: Team
    @Environment(\.dismiss) private var dismiss
    @StateObject var viewModel: TeamWorkspaceViewModel
    
    init(team: Team) {
        self.team = team
        self._viewModel = StateObject(wrappedValue: TeamWorkspaceViewModel(team: team))
    }

    private func handleSwitchTeam() {
        viewModel.handleSwitchTeam(dismiss: dismiss)
    }

    var body: some View {
        NavigationStack {
            TabView(selection: $viewModel.selectedTab) {
                TeamOverviewTab(
                    team: team,
                    athleteCount: team.athletes?.count ?? 0,
                    sessionCount: team.practiceSessions?.count ?? 0,
                    onSwitchTeam: handleSwitchTeam
                )
                .tabItem {
                    Label("Overview", systemImage: "house.fill")
                        .accessibilityLabel("Team Overview")
                        .accessibilityHint("View team details and summary")
                }
                .tag(TeamTab.overview)

                TeamAthletesTab(team: team, onSwitchTeam: handleSwitchTeam, athleteViewModel: viewModel.athleteViewModel)
                .tabItem {
                    Label("Athletes", systemImage: "person.3")
                        .accessibilityLabel("Team Athletes")
                        .accessibilityHint("View and manage team athletes")
                }
                .tag(TeamTab.athletes)

                StuntsTab(
                    team: team,
                    routine: team.routine,
                    onSwitchTeam: handleSwitchTeam,
                    viewContext: team.managedObjectContext!,
                    skillViewModel: viewModel.skillViewModel,
                    stuntGroupViewModel: viewModel.stuntGroupViewModel
                )
                .tabItem {
                    Label("Stunts", systemImage: "person.3.fill")
                        .accessibilityLabel("Stunts & Groups")
                        .accessibilityHint("Manage stunt groups and stunt skills")
                }
                .tag(TeamTab.stunts)

                RoutineTab(
                    team: team,
                    routine: team.routine,
                    onSwitchTeam: handleSwitchTeam,
                    skillViewModel: viewModel.skillViewModel,
                    routineViewModel: viewModel.routineViewModel
                )
                .tabItem {
                    Label("Routine", systemImage: "list.bullet.rectangle")
                        .accessibilityLabel("Team Routine")
                        .accessibilityHint("View and edit team routine")
                }
                .tag(TeamTab.routine)

                PracticeTrackerView()
                    .environmentObject(viewModel.practiceTrackerViewModel)
                    .environmentObject(viewModel.skillViewModel)
                    .environmentObject(viewModel.stuntGroupViewModel)
                    .tabItem {
                        Label("Run-thrus", systemImage: "chart.bar.doc.horizontal")
                            .accessibilityLabel("Practice Sessions")
                            .accessibilityHint("View and track practice sessions")
                    }
                    .tag(TeamTab.practice)
            }
            .overlay {
                if let message = viewModel.loadingMessage {
                    LoadingOverlayView(message: message)
                }
            }
            .navigationTitle(team.name ?? "Team")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // Toolbar items are defined in the extension below
                dynamicToolbar
            }
            .onAppear {
                viewModel.onViewAppear()
            }
            .sheet(item: $viewModel.activeSheet) { sheet in
                switch sheet {
                case .addAthlete:
                    AddAthleteView.addAthlete(team: team) {
                        viewModel.athleteViewModel.prepareForAddAthlete()
                        NotificationCenter.default.post(name: .athleteDataChanged, object: nil)
                    }
                    .environmentObject(viewModel.athleteViewModel)
                case .addStuntGroup:
                    AddStuntGroupView(team: viewModel.team, stuntGroupViewModel: viewModel.stuntGroupViewModel)
                        .environmentObject(viewModel.stuntGroupViewModel)
                case .addStuntSkill:
                    if let routine = viewModel.team.routine {
                        AddSkillView(
                            routine: routine,
                            sectionName: "Stunts",
                            sectionNumber: Int16((routine.skills?.count ?? 0) + 1)
                        )
                        .environmentObject(viewModel.skillViewModel)
                    } else {
                        EmptyView() // Should not happen as button is disabled
                    }
                }
            }
            .fixNavigationBarConstraints() // Fix for Auto Layout constraint violations in the toolbar
        }
    }
}

/// A helper to fix a typo in the StuntsTab initialization within TeamWorkspaceView.
fileprivate extension TeamWorkspaceView {
    @ViewBuilder
    private var stuntsTab: some View {
        StuntsTab(
            team: team,
            routine: team.routine,
            onSwitchTeam: handleSwitchTeam,
            viewContext: team.managedObjectContext!,
            skillViewModel: viewModel.skillViewModel,
            stuntGroupViewModel: viewModel.stuntGroupViewModel
        )
    }
}
// MARK: - Dynamic Toolbar
extension TeamWorkspaceView {
    @ToolbarContentBuilder
    private var dynamicToolbar: some ToolbarContent {
        // --- Leading Items ---
        ToolbarItem(placement: .navigationBarLeading) {
            Button("Switch Team") {
                handleSwitchTeam()
            }
        }

        // --- Trailing Items (Tab-Specific) ---
        switch viewModel.selectedTab {
        case .athletes:
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Add Athlete") {
                    viewModel.activeSheet = .addAthlete
                }
            }
        case .stunts:
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button(action: { viewModel.activeSheet = .addStuntGroup }) {
                        Label("Add Stunt Group", systemImage: "person.3.fill")
                    }
                    
                    if viewModel.stuntsTabViewModel.routine != nil {
                        Button(action: { viewModel.activeSheet = .addStuntSkill }) {
                            Label("Add Stunt Skill", systemImage: "star.fill")
                        }
                        
                        Divider()
                        
                        Button(action: {
                            Task {
                                await viewModel.skillViewModel.assignStuntGroupsToRoutine(viewModel.team.routine!)
                            }
                        }) {
                            Label("Auto-Assign All Groups", systemImage: "wand.and.stars")
                        }
                    }
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                }
            }
        default:
            ToolbarItem(placement: .navigationBarTrailing) {
                EmptyView()
            }
        }
    }
}

// MARK: - Preview

#Preview {
    TeamWorkspaceViewPreview()
}

private struct TeamWorkspaceViewPreview: View {
    var body: some View {
        let context = PersistenceController.preview.container.viewContext
        let team = Team(context: context)
        team.id = UUID()
        team.name = "Sample Team"
        team.level = 1
        team.createdDate = Date()
        
        return TeamWorkspaceView(team: team)
            .environment(\.managedObjectContext, context)
    }
}
