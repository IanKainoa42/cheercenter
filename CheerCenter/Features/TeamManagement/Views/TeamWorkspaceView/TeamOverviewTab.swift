import CoreData
import Foundation
import SwiftUI

struct TeamOverviewTab: View {
    let team: Team
    let athleteCount: Int
    let sessionCount: Int
    let onSwitchTeam: () -> Void
    @State private var skillCounts: [CategorySkillCount] = []

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                TeamHeaderSection(
                    team: team,
                    athleteCount: athleteCount,
                    sessionCount: sessionCount
                )
                
                QuickActionsSection(team: team)
                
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
        athleteCount: 12,
        sessionCount: 5,
        onSwitchTeam: {}
    )
    .environment(\.managedObjectContext, context)
}
