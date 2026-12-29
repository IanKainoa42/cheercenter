import CoreData
import SwiftUI

struct TeamWorkspaceView: View {
    let team: Team
    @EnvironmentObject private var appState: AppStateManager
    @StateObject var viewModel: TeamWorkspaceViewModel
    @FetchRequest
    private var competitions: FetchedResults<Competition>

    init(team: Team) {
        self.team = team
        self._viewModel = StateObject(
            wrappedValue: DependencyContainer.shared.createTeamWorkspaceViewModel(team: team))
        self._competitions = FetchRequest(
            sortDescriptors: [],
            predicate: NSPredicate(format: "team == %@", team)
        )
    }

    /// Initializer for testing and previews, allowing injection of a view model.
    internal init(team: Team, viewModel: TeamWorkspaceViewModel) {
        self.team = team
        self._viewModel = StateObject(wrappedValue: viewModel)
        self._competitions = FetchRequest(
            sortDescriptors: [],
            predicate: NSPredicate(format: "team == %@", team)
        )
    }

    private var navigationTitle: String {
        if viewModel.selectedTab == .overview {
            return team.name ?? TeamTab.overview.navigationTitle
        }
        return viewModel.selectedTab.navigationTitle
    }

    private func handleSwitchTeam() {
        appState.clearSelection()
    }

    private var shouldShowTicker: Bool {
        if viewModel.selectedTab == .competition {
            return !competitions.isEmpty
        }
        return true
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                TabView(selection: $viewModel.selectedTab) {
                    overviewTab
                    athletesTab
                    stuntGroupsTab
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
                    if shouldShowTicker {
                        ScoringTickerView(score: score)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    } else if viewModel.selectedTab == .competition {
                        Text("Add a competition to see scoring insights")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(Color.black)
                            .overlay(
                                Rectangle()
                                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
                                    .padding(.top, -1)
                            )
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
            }
            .background(AppConfiguration.Colors.secondaryBackground)
            .environmentObject(viewModel)
            .navigationTitle(navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                leadingToolbarItem
            }
            .toolbar {
                if viewModel.selectedTab == .stuntGroups {
                    stuntGroupsToolbarItem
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
            score: viewModel.scoringEngine.currentScore,
            onAddCompetition: {
                viewModel.selectedTab = .competition
                viewModel.competitionViewModel.prepareForNewCompetition()
            },
            onStartPractice: {
                viewModel.selectedTab = .practice
                viewModel.practiceTrackerViewModel.prepareForNewSession()
            },
            onGoToRoutine: {
                viewModel.selectedTab = .routine
            }
        )
        .tabItem {
            Label {
                Text(TeamTab.overview.tabTitle)
            } icon: {
                TeamTab.overview.brandIcon.image()
            }
        }
        .accessibilityLabel(TeamTab.overview.accessibilityLabel)
        .accessibilityIdentifier("tab_overview")
        .tag(TeamTab.overview)
    }

    @ViewBuilder
    private var athletesTab: some View {
        TeamAthletesTab(team: team, athleteViewModel: viewModel.athleteViewModel)
            .environmentObject(viewModel.skillViewModel)
            .tabItem {
                Label {
                    Text(TeamTab.athletes.tabTitle)
                } icon: {
                    TeamTab.athletes.brandIcon.image()
                }
                .accessibilityLabel(TeamTab.athletes.accessibilityLabel)
                .accessibilityHint(TeamTab.athletes.accessibilityHint)
            }
            .accessibilityIdentifier("tab_athletes")
            .tag(TeamTab.athletes)
    }

    @ViewBuilder
    private var stuntGroupsTab: some View {
        StuntsTab(viewModel: viewModel.stuntsTabViewModel) {
            viewModel.selectedTab = .routine
        }
        .environmentObject(viewModel.skillViewModel)
        .environmentObject(viewModel.stuntGroupViewModel)
        .tabItem {
            Label {
                Text(TeamTab.stuntGroups.tabTitle)
            } icon: {
                TeamTab.stuntGroups.brandIcon.image()
            }
            .accessibilityLabel(TeamTab.stuntGroups.accessibilityLabel)
            .accessibilityHint(TeamTab.stuntGroups.accessibilityHint)
        }
        .accessibilityIdentifier("tab_stunt_groups")
        .tag(TeamTab.stuntGroups)
    }

    @ViewBuilder
    private var scoresheetTab: some View {
        RoutineScoringView(team: team)
            .environmentObject(viewModel.skillViewModel)
            .tabItem {
                Label {
                    Text(TeamTab.scoresheet.tabTitle)
                } icon: {
                    TeamTab.scoresheet.brandIcon.image()
                }
                .accessibilityLabel(TeamTab.scoresheet.accessibilityLabel)
                .accessibilityHint(TeamTab.scoresheet.accessibilityHint)
            }
            .accessibilityIdentifier("tab_scoresheet")
            .tag(TeamTab.scoresheet)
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
            Label {
                Text(TeamTab.routine.tabTitle)
            } icon: {
                TeamTab.routine.brandIcon.image()
            }
            .accessibilityLabel(TeamTab.routine.accessibilityLabel)
            .accessibilityHint(TeamTab.routine.accessibilityHint)
        }
        .accessibilityIdentifier("tab_routine")
        .tag(TeamTab.routine)
    }

    @ViewBuilder
    private var practiceTab: some View {
        PracticeTrackerView(team: team)
            .environmentObject(viewModel.practiceTrackerViewModel)
            .environmentObject(viewModel.skillViewModel)
            .environmentObject(viewModel.stuntGroupViewModel)
            .tabItem {
                Label {
                    Text(TeamTab.practice.tabTitle)
                } icon: {
                    TeamTab.practice.brandIcon.image()
                }
                .accessibilityLabel(TeamTab.practice.accessibilityLabel)
                .accessibilityHint(TeamTab.practice.accessibilityHint)
            }
            .accessibilityIdentifier("tab_practice")
            .tag(TeamTab.practice)
    }

    @ViewBuilder
    private var competitionTab: some View {
        CompetitionTab(team: team)
            .environmentObject(viewModel.competitionViewModel)
            .tabItem {
                Label {
                    Text(TeamTab.competition.tabTitle)
                } icon: {
                    TeamTab.competition.brandIcon.image()
                }
                .accessibilityLabel(TeamTab.competition.accessibilityLabel)
                .accessibilityHint(TeamTab.competition.accessibilityHint)
            }
            .accessibilityIdentifier("tab_competition")
            .tag(TeamTab.competition)
    }

    @ViewBuilder
    private func sheetContent(for sheet: ActiveSheet) -> some View {
        switch sheet {
        case .addAthlete:
            AddAthleteView.addAthlete(team: viewModel.team) {
                viewModel.athleteViewModel.prepareForAddAthlete()
                NotificationCenter.default.post(name: .athleteDataChanged, object: nil)
            }
            .environmentObject(viewModel.athleteViewModel)
        case .editAthlete(let athlete):
            AddAthleteView.editAthlete(team: viewModel.team, athlete: athlete) {
                NotificationCenter.default.post(name: .athleteDataChanged, object: nil)
            }
            .environmentObject(viewModel.athleteViewModel)
        case .assignSkills(let athlete):
            AthleteSkillSelectionView(athlete: athlete)
                .environmentObject(appState)
        case .addStuntGroup:
            AddStuntGroupView(
                team: viewModel.team, stuntGroupViewModel: viewModel.stuntGroupViewModel
            )
            .environmentObject(viewModel.stuntGroupViewModel)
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
        case .multipleAthletesInspector(let selectedAthletes):
            MultipleAthletesInspectorView(
                selectedAthleteIDs: selectedAthletes,
                team: team
            )
            .environmentObject(viewModel.athleteViewModel)
            .environmentObject(viewModel.skillViewModel)
        case .editTeam(let team):
            AddTeamView.editTeam(team: team)
        }
    }
}

// MARK: - Dynamic Toolbar
extension TeamWorkspaceView {
    @ToolbarContentBuilder
    private var leadingToolbarItem: some ToolbarContent {
        ToolbarItem(placement: .navigation) {
            Button(
                action: {
                    handleSwitchTeam()
                },
                label: {
                    HStack(spacing: 5) {
                        Image(systemName: "chevron.left")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(BrandIconColor.token)
                        Text("Teams")
                    }
                })
            .accessibilityLabel("Back to Teams")
            .accessibilityIdentifier("workspace_back_button")
        }
    }

    @ToolbarContentBuilder
    private var stuntGroupsToolbarItem: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            stuntGroupsMenu
        }
    }

    @ToolbarContentBuilder
    private var practiceToolbarItem: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Button {
                viewModel.practiceTrackerViewModel.prepareForNewSession()
            } label: {
                BrandIconView(icon: .plus, size: 18)
            }
            .accessibilityLabel("Log Session")
        }
    }

    @ToolbarContentBuilder
    private var competitionToolbarItem: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Button {
                viewModel.competitionViewModel.prepareForNewCompetition()
            } label: {
                BrandIconView(icon: .plus, size: 18)
            }
            .accessibilityLabel("Create Competition")
        }
    }

    @ToolbarContentBuilder
    private var settingsToolbarItem: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Button {
                viewModel.activeSheet = .settings
            } label: {
                BrandIconView(icon: .settings, size: 22)
            }
            .accessibilityLabel("Settings")
        }
    }

    @ViewBuilder
    private var stuntGroupsMenu: some View {
        Button {
            viewModel.activeSheet = ActiveSheet.addStuntGroup
        } label: {
            BrandIconView(icon: .plus, size: 18)
        }
        .accessibilityLabel("Create Group")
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
