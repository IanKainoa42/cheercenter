import CoreData
import SwiftUI

struct TeamWorkspaceView: View {
    let team: Team
    @EnvironmentObject private var appState: AppStateManager
    @StateObject var viewModel: TeamWorkspaceViewModel

    init(team: Team) {
        self.team = team
        self._viewModel = StateObject(
            wrappedValue: DependencyContainer.shared.createTeamWorkspaceViewModel(team: team))
    }

    /// Initializer for testing and previews, allowing injection of a view model.
    internal init(team: Team, viewModel: TeamWorkspaceViewModel) {
        self.team = team
        self._viewModel = StateObject(wrappedValue: viewModel)
    }

    private var navigationTitle: String {
        switch viewModel.selectedTab {
        case .overview:
            return team.name ?? "Team"
        case .athletes:
            return "Athletes"
        case .stunts:
            return "Stunts"
        case .routine:
            return "Routine"
        case .scoresheet:
            return "Scoresheet"
        case .practice:
            return "Run-thrus"
        case .competition:
            return "Competitions"
        }
    }

    private func handleSwitchTeam() {
        appState.clearSelection()
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                TabView(selection: $viewModel.selectedTab) {
                    overviewTab
                    athletesTab
                    stuntsTab
                    routineTab
                    scoresheetTab
                    practiceTab
                    competitionTab
                }
                .overlay {
                    if let message = viewModel.loadingMessage {
                        LoadingOverlayView(message: message)
                    }
                }

                if let score = viewModel.scoringEngine.currentScore {
                    ScoringTickerView(score: score)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .environmentObject(viewModel)
            .navigationTitle(navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                leadingToolbarItem
            }
            // Apply distinct toolbar items directly to avoid builder complexity issues
            .toolbar {
                if viewModel.selectedTab == .athletes {
                    athletesToolbarItem
                }
            }
            .toolbar {
                if viewModel.selectedTab == .stunts {
                    stuntsToolbarItem
                }
            }
            .toolbar {
                if viewModel.selectedTab == .practice {
                    practiceToolbarItem
                }
            }
            .toolbar {
                if viewModel.selectedTab == .competition {
                    competitionToolbarItem
                }
            }
            .toolbar {
                if viewModel.selectedTab == .scoresheet {
                    scoresheetToolbarItem
                }
            }
            .toolbar {
                settingsToolbarItem
            }
            .onAppear {
                viewModel.onViewAppear()
                // Force refresh scoring to ensure ticker shows latest calculations
                viewModel.scoringEngine.scoreRoutine(for: team)
            }
            .sheet(item: $viewModel.activeSheet) { sheet in
                sheetContent(for: sheet)
            }
            .navigationDestination(for: StuntGroup.self) { stuntGroup in
                EditStuntGroupView(
                    stuntGroup: stuntGroup,
                    stuntGroupViewModel: viewModel.stuntGroupViewModel
                )
            }
            .navigationDestination(for: Competition.self) { competition in
                CompetitionDetailView(competition: competition)
                    .environmentObject(viewModel.competitionViewModel)
            }
            .navigationDestination(for: PracticeSession.self) { session in
                PracticeSessionDetailView(session: session)
                    .environmentObject(viewModel.practiceTrackerViewModel)
                    .environmentObject(viewModel.skillViewModel)
                    .environmentObject(viewModel.stuntGroupViewModel)
            }
        }
    }

    @ViewBuilder
    private var overviewTab: some View {
        TeamDashboardView(
            viewModel: TeamDashboardViewModel(
                team: team,
                context: team.managedObjectContext
                    ?? PersistenceController.shared.container.viewContext
            ),
            score: viewModel.scoringEngine.currentScore
        )
        .tabItem {
            Label("Overview", systemImage: "house.fill")
        }
        .accessibilityLabel("Overview Tab")
        .accessibilityIdentifier("tab_overview")
        .tag(TeamTab.overview)
    }

    @ViewBuilder
    private var athletesTab: some View {
        TeamAthletesTab(team: team, athleteViewModel: viewModel.athleteViewModel)
            .environmentObject(viewModel.skillViewModel)
            .tabItem {
                Label("Athletes", systemImage: "person.3")
                    .accessibilityLabel("Team Athletes")
                    .accessibilityHint("View and manage team athletes")
            }
            .accessibilityIdentifier("tab_athletes")
            .tag(TeamTab.athletes)
    }

    @ViewBuilder
    private var stuntsTab: some View {
        StuntsTab(viewModel: viewModel.stuntsTabViewModel) {
            viewModel.selectedTab = .routine
        }
        .environmentObject(viewModel.skillViewModel)
        .environmentObject(viewModel.stuntGroupViewModel)
        .tabItem {
            Label("Stunts", systemImage: "person.3.fill")
                .accessibilityLabel("Stunts & Groups")
                .accessibilityHint("Manage stunt groups and stunt skills")
        }
        .accessibilityIdentifier("tab_stunts")
        .tag(TeamTab.stunts)
    }

    @ViewBuilder
    private var routineTab: some View {
        RoutineTab(
            team: team
        )
        .environmentObject(viewModel.skillViewModel)
        .environmentObject(viewModel.routineViewModel)
        .environmentObject(viewModel.stuntGroupViewModel)
        .tabItem {
            Label("Routine", systemImage: "list.bullet.rectangle")
                .accessibilityLabel("Team Routine")
                .accessibilityHint("View and edit team routine")
        }
        .accessibilityIdentifier("tab_routine")
        .tag(TeamTab.routine)
    }

    @ViewBuilder
    private var scoresheetTab: some View {
        ScoresheetTab(team: team)
            .tabItem {
                Label("Scoresheet", systemImage: "doc.text.fill")
                    .accessibilityLabel("Scoresheet")
                    .accessibilityHint("View skills grouped by scoring category")
            }
            .accessibilityIdentifier("tab_scoresheet")
            .tag(TeamTab.scoresheet)
    }

    @ViewBuilder
    private var practiceTab: some View {
        PracticeTrackerView(team: team)
            .environmentObject(viewModel.practiceTrackerViewModel)
            .environmentObject(viewModel.skillViewModel)
            .environmentObject(viewModel.stuntGroupViewModel)
            .tabItem {
                Label("Run-thrus", systemImage: "chart.bar.doc.horizontal")
                    .accessibilityLabel("Practice Sessions")
                    .accessibilityHint("View and track practice sessions")
            }
            .accessibilityIdentifier("tab_practice")
            .tag(TeamTab.practice)
    }

    @ViewBuilder
    private var competitionTab: some View {
        CompetitionTab(team: team)
            .environmentObject(viewModel.competitionViewModel)
            .tabItem {
                Label("Competition", systemImage: "trophy")
                    .accessibilityLabel("Competitions")
                    .accessibilityHint("View and track competition results")
            }
            .accessibilityIdentifier("tab_competition")
            .tag(TeamTab.competition)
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
            AddStuntGroupView(
                team: viewModel.team, stuntGroupViewModel: viewModel.stuntGroupViewModel
            )
            .environmentObject(viewModel.stuntGroupViewModel)
        case .addStuntSkill:
            if let routine = viewModel.team.routine {
                UnifiedSkillPickerView(
                    routine: routine,
                    sectionName: "Stunts",
                    sectionNumber: Int16((routine.skills?.count ?? 0) + 1),
                    selectionMode: .single,
                    filterToStuntSkillsOnly: true
                )
                .environmentObject(viewModel.skillViewModel)
            } else {
                EmptyView()  // Should not happen as button is disabled
            }
        case .settings:
            NavigationStack {
                SettingsView()
            }
        case .athleteAnalytics(let athlete):
            NavigationStack {
                AthleteAnalyticsView(
                    athlete: athlete,
                    context: athlete.managedObjectContext
                        ?? PersistenceController.shared.container.viewContext
                )
            }
            .environmentObject(viewModel.athleteViewModel)
        }
    }
}

// MARK: - Dynamic Toolbar
extension TeamWorkspaceView {
    @ToolbarContentBuilder
    private var leadingToolbarItem: some ToolbarContent {
        ToolbarItem(placement: .navigationBarLeading) {
            Button(
                action: {
                    handleSwitchTeam()
                },
                label: {
                    HStack(spacing: 5) {
                        Image(systemName: "chevron.left")
                            .font(.body.weight(.semibold))
                        Text("Teams")
                    }
                })
        }
    }

    @ToolbarContentBuilder
    private var scoresheetToolbarItem: some ToolbarContent {
        ToolbarItem(placement: .navigationBarTrailing) {
            Button {
                viewModel.selectedTab = .routine
            } label: {
                Label("Edit Routine", systemImage: "pencil")
            }
            .accessibilityLabel("Edit Routine")
        }
    }

    @ToolbarContentBuilder
    private var athletesToolbarItem: some ToolbarContent {
        ToolbarItem(placement: .navigationBarTrailing) {
            Button {
                viewModel.activeSheet = ActiveSheet.addAthlete
            } label: {
                Label("Add Athlete", systemImage: "plus")
            }
        }
    }

    @ToolbarContentBuilder
    private var stuntsToolbarItem: some ToolbarContent {
        ToolbarItem(placement: .navigationBarTrailing) {
            stuntsMenu
        }
    }

    @ToolbarContentBuilder
    private var practiceToolbarItem: some ToolbarContent {
        ToolbarItem(placement: .navigationBarTrailing) {
            Button {
                viewModel.practiceTrackerViewModel.prepareForNewSession()
            } label: {
                Label("Add Run-thru", systemImage: "plus")
            }
        }
    }

    @ToolbarContentBuilder
    private var competitionToolbarItem: some ToolbarContent {
        ToolbarItem(placement: .navigationBarTrailing) {
            Button {
                viewModel.competitionViewModel.prepareForNewCompetition()
            } label: {
                Label("Add Competition", systemImage: "plus")
            }
        }
    }

    @ToolbarContentBuilder
    private var settingsToolbarItem: some ToolbarContent {
        ToolbarItem(placement: .navigationBarTrailing) {
            Button {
                viewModel.activeSheet = .settings
            } label: {
                Image(systemName: "gear")
            }
        }
    }

    @ViewBuilder
    private var stuntsMenu: some View {
        if viewModel.stuntsTabViewModel.routine != nil {
            Menu {
                Button(
                    action: { viewModel.activeSheet = ActiveSheet.addStuntGroup },
                    label: {
                        Label("Add Stunt Group", systemImage: "person.3.fill")
                    })

                Button(
                    action: { viewModel.activeSheet = ActiveSheet.addStuntSkill },
                    label: {
                        Label("Add Stunt Skill", systemImage: "star.fill")
                    })

                Divider()

                Button(
                    action: {
                        if let routine = viewModel.team.routine {
                            Task {
                                await viewModel.skillViewModel.assignStuntGroupsToRoutine(routine)
                            }
                        }
                    },
                    label: {
                        Label("Auto-Assign All Groups", systemImage: "wand.and.stars")
                    })
            } label: {
                Image(systemName: "plus.circle.fill")
                    .font(.title3)
            }
        } else {
            // Direct action when no routine exists to simplify flow
            Button {
                viewModel.activeSheet = ActiveSheet.addStuntGroup
            } label: {
                Image(systemName: "plus")
            }
        }
    }
}

// MARK: - Preview

#if DEBUG
    #Preview {
        TeamWorkspaceViewPreview()
    }

    @MainActor
    private struct TeamWorkspaceViewPreview: View {
        private let previewData = createPreviewData()

        var body: some View {
            TeamWorkspaceView(team: previewData.team, viewModel: previewData.viewModel)
                .environment(\.managedObjectContext, previewData.context)
        }

        @MainActor
        private static func createPreviewData() -> (
            team: Team, context: NSManagedObjectContext, viewModel: TeamWorkspaceViewModel
        ) {
            let controller = PersistenceController(inMemory: true)
            let context = controller.container.viewContext

            let team = Team(context: context)
            team.id = UUID()
            team.name = "Preview Team"
            team.level = 1
            team.createdDate = Date()

            let routine = Routine(context: context)
            routine.id = UUID()
            routine.createdDate = Date()
            routine.team = team

            // Create some sample skills
            let skill1 = Skill(context: context)
            skill1.id = UUID()
            skill1.name = "Skill 1"
            skill1.difficulty = "Level 1"
            skill1.sectionName = "Stunts"
            skill1.sectionOrder = 1
            skill1.routine = routine

            let skill2 = Skill(context: context)
            skill2.id = UUID()
            skill2.name = "Skill 2"
            skill2.difficulty = "Level 1"
            skill2.sectionName = "Stunts"
            skill2.sectionOrder = 2
            skill2.routine = routine

            let skill3 = Skill(context: context)
            skill3.id = UUID()
            skill3.name = "Skill 3"
            skill3.difficulty = "Level 1"
            skill3.sectionName = "Stunts"
            skill3.sectionOrder = 3
            skill3.routine = routine

            let skill4 = Skill(context: context)
            skill4.id = UUID()
            skill4.name = "Skill 4"
            skill4.difficulty = "Level 1"
            skill4.sectionName = "Stunts"
            skill4.sectionOrder = 4
            skill4.routine = routine

            let skill5 = Skill(context: context)
            skill5.id = UUID()
            skill5.name = "Skill 5"
            skill5.difficulty = "Level 1"
            skill5.sectionName = "Stunts"
            skill5.sectionOrder = 5
            skill5.routine = routine

            _ = try? context.save()

            // Create mock view models for the preview
            let coreDataService = BaseCoreDataService(context: context)
            let athleteVM = AthleteViewModel(coreDataService: coreDataService)
            let stuntGroupVM = StuntGroupViewModel(coreDataService: coreDataService)
            let skillVM = SkillViewModel(coreDataService: coreDataService)
            let routineVM = RoutineViewModel(
                categoryService: SkillCategoryService.shared,
                routineCRUDService: RoutineCRUDService(context: context))
            let practiceTrackerVM = PracticeTrackerViewModel(coreDataService: coreDataService)
            let competitionVM = CompetitionViewModel(coreDataService: coreDataService)
            let stuntsTabVM = StuntsTabViewModel(
                team: team, routine: team.routine, viewContext: context, skillViewModel: skillVM,
                stuntGroupViewModel: stuntGroupVM)

            let workspaceVM = TeamWorkspaceViewModel(
                team: team,
                dependencies: TeamWorkspaceDependencies(
                    athleteViewModel: athleteVM,
                    stuntGroupViewModel: stuntGroupVM,
                    skillViewModel: skillVM,
                    routineViewModel: routineVM,
                    practiceTrackerViewModel: practiceTrackerVM,
                    stuntsTabViewModel: stuntsTabVM,
                    competitionViewModel: competitionVM
                )
            )

            return (team: team, context: context, viewModel: workspaceVM)
        }
    }
#endif
