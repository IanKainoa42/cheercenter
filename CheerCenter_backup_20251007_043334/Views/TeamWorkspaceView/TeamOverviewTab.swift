import SwiftUI
import CoreData
import Foundation

struct TeamOverviewTab: View {
    let team: Team
    let athleteCount: Int
    let sessionCount: Int
    let onSwitchTeam: () -> Void
    @StateObject private var skillCountingService = SkillCountingService.shared
    @State private var skillCounts: [CategorySkillCount] = []

    var body: some View {
        NavigationStack {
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
            .navigationTitle("Overview")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    SwitchTeamButton(action: onSwitchTeam)
                }
            }
            .onAppear {
                loadSkillCounts()
            }
            .onReceive(NotificationCenter.default.publisher(for: .athleteDataChanged)) { _ in
                loadSkillCounts()
            }
        }
    }
    
    private func loadSkillCounts() {
        skillCounts = skillCountingService.getSkillCountsForTeam(team as NSManagedObject)
    }
}

// MARK: - Team Header Section

private struct TeamHeaderSection: View {
    let team: Team
    let athleteCount: Int
    let sessionCount: Int
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                Text(team.name ?? "Unnamed Team")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                Spacer()
                LevelBadge(level: Int(team.level))
            }
            HStack(spacing: 20) {
                TeamStatCard(
                    title: "Athletes",
                    value: "\(athleteCount)",
                    icon: "person.3.fill",
                    color: .blue
                )
                TeamStatCard(
                    title: "Practice Sessions",
                    value: "\(sessionCount)",
                    icon: "chart.bar.doc.horizontal.fill",
                    color: .green
                )
                TeamStatCard(
                    title: "Routine",
                    value: team.routine != nil ? "Created" : "None",
                    icon: "list.bullet.rectangle.fill",
                    color: team.routine != nil ? .orange : .gray
                )
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.gray.opacity(0.1))
        )
    }
}

// MARK: - Quick Actions Section

private struct QuickActionsSection: View {
    let team: Team
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Quick Actions")
                .font(.headline)
                .padding(.horizontal)
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 12) {
                NavigationLink(destination: TeamDetailsView(team: team)) {
                    QuickActionCardContent(
                        title: "Team Details",
                        icon: "info.circle",
                        color: .indigo,
                        isEnabled: true
                    )
                }
                .buttonStyle(PlainButtonStyle())
                
                NavigationLink(destination: PracticeTrackerView(team: team, onSwitchTeam: {})) {
                    QuickActionCardContent(
                        title: "Practice Tracker",
                        icon: "chart.bar.doc.horizontal",
                        color: .green,
                        isEnabled: true
                    )
                }
                .buttonStyle(PlainButtonStyle())
                
                NavigationLink(destination: AddAthleteView(team: team)) {
                    QuickActionCardContent(
                        title: "Add Athletes",
                        icon: "person.badge.plus",
                        color: .blue,
                        isEnabled: true
                    )
                }
                .buttonStyle(PlainButtonStyle())
                
                if team.routine != nil {
                    NavigationLink(destination: RoutineScoringView(team: team)) {
                        QuickActionCardContent(
                            title: "Routine Scoring",
                            icon: "star.circle",
                            color: .purple,
                            isEnabled: true
                        )
                    }
                    .buttonStyle(PlainButtonStyle())
                } else {
                    QuickActionCardContent(
                        title: "Routine Scoring",
                        icon: "star.circle",
                        color: .purple,
                        isEnabled: false
                    )
                }
            }
            .padding(.horizontal)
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
    
    return TeamOverviewTab(
        team: team,
        athleteCount: 12,
        sessionCount: 5,
        onSwitchTeam: {}
    )
    .environment(\.managedObjectContext, context)
}
