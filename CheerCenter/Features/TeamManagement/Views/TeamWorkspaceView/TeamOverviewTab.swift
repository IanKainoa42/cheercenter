import CoreData
import Foundation
import SwiftUI

struct TeamOverviewTab: View {
    let team: Team
    let onSwitchTeam: () -> Void
    @State private var skillCounts: [CategorySkillCount] = []
    @StateObject private var routineScriptViewModel: RoutineScriptViewModel

    init(team: Team, onSwitchTeam: @escaping () -> Void) {
        self.team = team
        self.onSwitchTeam = onSwitchTeam
        _routineScriptViewModel = StateObject(wrappedValue: RoutineScriptViewModel(team: team))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                TeamHeaderSection(
                    team: team
                )
                
                QuickActionsSection(team: team)
                
                RoutineScriptView(viewModel: routineScriptViewModel)
                
                // Skill Counters Section
                if team.routine != nil {
                    SkillCountersView(skillCounts: skillCounts)
                }
            }
            .padding()
        }
        .onAppear {
            loadSkillCounts()
        }
        .onReceive(NotificationCenter.default.publisher(for: .athleteDataChanged)) { _ in
            loadSkillCounts()
        }
    }
    
    private func loadSkillCounts() {
        skillCounts = SkillCountingService.shared.getSkillCountsForTeam(team as NSManagedObject)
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
    
    return TeamOverviewTab(
        team: team,
        onSwitchTeam: {}
    )
    .environment(\.managedObjectContext, context)
}
