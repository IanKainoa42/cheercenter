import CoreData
import Foundation
import SwiftUI

struct TeamOverviewTab: View {
    let team: Team
    @ObservedObject private var workspaceViewModel: TeamWorkspaceViewModel
    @State private var skillCounts: [CategorySkillCount] = []
    @StateObject private var routineScriptViewModel: RoutineScriptViewModel

    init(team: Team, workspaceViewModel: TeamWorkspaceViewModel) {
        self.team = team
        self._workspaceViewModel = ObservedObject(wrappedValue: workspaceViewModel)
        _routineScriptViewModel = StateObject(wrappedValue: RoutineScriptViewModel(team: team))
    }

    var body: some View {
        ZStack {
            backgroundGradient
            mainContent
        }
        .onAppear {
            loadSkillCounts()
        }
        .onReceive(NotificationCenter.default.publisher(for: .athleteDataChanged)) { _ in
            loadSkillCounts()
        }
    }

    // MARK: - Subviews

    private var backgroundGradient: some View {
        LinearGradient(
            colors: [Color.blue.opacity(0.1), Color.purple.opacity(0.1)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
    }

    private var mainContent: some View {
        ScrollView {
            VStack(spacing: 20) {
                TeamHeaderSection(
                    team: team
                )

                QuickActionsSection(team: team, workspaceViewModel: workspaceViewModel)

                RoutineScriptView(viewModel: routineScriptViewModel)

                // Skill Counters Section
                if team.routine != nil {
                    SkillCountersView(skillCounts: skillCounts)
                }
            }
            .padding()
        }
    }

    private func loadSkillCounts() {
        skillCounts = SkillCountingService.shared.getSkillCountsForTeam(team)
    }
}

// MARK: - Preview

#Preview {
    let context = PersistenceController.preview.container.viewContext
    let team: Team = {
        let t = Team(context: context)
        t.id = UUID()
        t.name = "Sample Team"
        t.level = 1
        t.createdDate = Date()
        return t
    }()

    let coreDataService = BaseCoreDataService(context: context)
    let athleteVM = AthleteViewModel(coreDataService: coreDataService)
    let stuntGroupVM = StuntGroupViewModel(coreDataService: coreDataService)
    let skillVM = SkillViewModel(coreDataService: coreDataService)
    let routineVM = RoutineViewModel(
        categoryService: CategoryService.shared,
        routineCRUDService: RoutineCRUDService(context: context))
    let practiceTrackerVM = PracticeTrackerViewModel(coreDataService: coreDataService)
    let competitionVM = CompetitionViewModel(coreDataService: coreDataService)
    let stuntsTabVM = StuntsTabViewModel(
        team: team, routine: team.routine, viewContext: context, skillViewModel: skillVM,
        stuntGroupViewModel: stuntGroupVM)

    let workspaceVM = TeamWorkspaceViewModel(
        team: team,
        athleteViewModel: athleteVM,
        stuntGroupViewModel: stuntGroupVM,
        skillViewModel: skillVM,
        routineViewModel: routineVM,
        practiceTrackerViewModel: practiceTrackerVM,
        stuntsTabViewModel: stuntsTabVM,
        competitionViewModel: competitionVM
    )

    TeamOverviewTab(
        team: team,
        workspaceViewModel: workspaceVM
    )
    .environment(\.managedObjectContext, context)
}
