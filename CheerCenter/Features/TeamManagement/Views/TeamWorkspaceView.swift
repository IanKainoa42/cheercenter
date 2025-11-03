import SwiftUI

struct TeamWorkspaceView: View {
    let team: Team
    @EnvironmentObject private var appState: AppStateManager
    @StateObject var viewModel: TeamWorkspaceViewModel
    
    init(team: Team) {
        self.team = team
        self._viewModel = StateObject(wrappedValue: DependencyContainer.shared.createTeamWorkspaceViewModel(team: team))
    }
    
    /// Initializer for testing and previews, allowing injection of a view model.
    internal init(team: Team, viewModel: TeamWorkspaceViewModel) {
        self.team = team
        self._viewModel = StateObject(wrappedValue: viewModel)
    }

    private func handleSwitchTeam() {
        appState.clearSelection()
    }

    var body: some View {
        NavigationStack {
            TabView(selection: $viewModel.selectedTab) {
                overviewTab
                athletesTab
                stuntsTab
                routineTab
                practiceTab
            }
            .overlay {
                if let message = viewModel.loadingMessage {
                    LoadingOverlayView(message: message)
                }
            }
            .navigationTitle(team.name ?? "Team")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                dynamicToolbar
            }
            .onAppear {
                viewModel.onViewAppear()
            }
            .sheet(item: $viewModel.activeSheet) { sheet in
                sheetContent(for: sheet)
            }
            .fixNavigationBarConstraints()
        }
    }
    
    @ViewBuilder
    private var overviewTab: some View {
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
    }
    
    @ViewBuilder
    private var athletesTab: some View {
        TeamAthletesTab(team: team, onSwitchTeam: handleSwitchTeam, athleteViewModel: viewModel.athleteViewModel)
            .tabItem {
                Label("Athletes", systemImage: "person.3")
                    .accessibilityLabel("Team Athletes")
                    .accessibilityHint("View and manage team athletes")
            }
            .tag(TeamTab.athletes)
    }
    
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
        .tabItem {
            Label("Stunts", systemImage: "person.3.fill")
                .accessibilityLabel("Stunts & Groups")
                .accessibilityHint("Manage stunt groups and stunt skills")
        }
        .tag(TeamTab.stunts)
    }
    
    @ViewBuilder
    private var routineTab: some View {
        RoutineTab(
            team: team,
            onSwitchTeam: handleSwitchTeam
        )
        .environmentObject(viewModel.skillViewModel)
        .environmentObject(viewModel.routineViewModel)
        .environmentObject(viewModel.stuntGroupViewModel)
        .tabItem {
            Label("Routine", systemImage: "list.bullet.rectangle")
                .accessibilityLabel("Team Routine")
                .accessibilityHint("View and edit team routine")
        }
        .tag(TeamTab.routine)
    }
    
    @ViewBuilder
    private var practiceTab: some View {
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
    
    @ViewBuilder
    private func sheetContent(for sheet: ActiveSheet) -> some View {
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
                    sectionNumber: Int16((routine.skills?.count ?? 0) + 1),
                    filterToStuntSkillsOnly: true
                )
                .environmentObject(viewModel.skillViewModel)
            } else {
                EmptyView() // Should not happen as button is disabled
            }
        }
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
        let context = SharedTestCoreDataStack.shared.managedObjectContext
        let factory = MockDataFactory(context: context)
        let team = factory.createCompleteTeam(name: "Preview Team", athleteCount: 5, skillCount: 10)
        
        // Create mock view models for the preview
        let coreDataService = BaseCoreDataService(context: context)
        let athleteVM = AthleteViewModel(coreDataService: coreDataService)
        let stuntGroupVM = StuntGroupViewModel(coreDataService: coreDataService)
        let skillVM = SkillViewModel(coreDataService: coreDataService)
        let routineVM = RoutineViewModel(coreDataService: coreDataService, categoryService: CategoryService.shared, routineCRUDService: RoutineCRUDService(context: context))
        let practiceTrackerVM = PracticeTrackerViewModel(coreDataService: coreDataService)
        let stuntsTabVM = StuntsTabViewModel(team: team, routine: team.routine, viewContext: context, skillViewModel: skillVM, stuntGroupViewModel: stuntGroupVM)
        
        let workspaceVM = TeamWorkspaceViewModel(
            team: team,
            coreDataService: coreDataService,
            athleteViewModel: athleteVM, stuntGroupViewModel: stuntGroupVM, skillViewModel: skillVM, routineViewModel: routineVM, practiceTrackerViewModel: practiceTrackerVM, stuntsTabViewModel: stuntsTabVM
        )
        
        return TeamWorkspaceView(team: team, viewModel: workspaceVM)
            .environment(\.managedObjectContext, context)
    }
}
