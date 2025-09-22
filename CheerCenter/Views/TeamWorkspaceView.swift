import SwiftUI
import CoreData

struct TeamWorkspaceView: View {
    let team: Team
    @Environment(\.dismiss) private var dismiss
    @StateObject private var selectionService = TeamSelectionService.shared
    @StateObject private var teamDataService = TeamDataService()
    @StateObject private var athleteViewModel = AthleteViewModel()
    @StateObject private var skillViewModel = SkillViewModel()
    @StateObject private var routineViewModel = RoutineViewModel()

    init(team: Team) {
        self.team = team
    }

    var body: some View {
        TabView {
            TeamOverviewTab(
                team: team,
                athletes: teamDataService.athletes,
                sessionCount: teamDataService.sessionCount
            )
            .tabItem {
                Image(systemName: "house.fill")
                Text("Overview")
            }

            TeamAthletesTab(team: team, athletes: teamDataService.athletes)
                .environmentObject(athleteViewModel)
            .tabItem {
                Image(systemName: "person.3")
                Text("Athletes")
            }

            RoutineTab(
                team: team,
                routine: team.routine,
                routineViewModel: routineViewModel,
                skillViewModel: skillViewModel
            )
            .tabItem {
                Image(systemName: "list.bullet.rectangle")
                Text("Routine")
            }

            PracticeTrackerView(team: team)
            .tabItem {
                Image(systemName: "chart.bar.doc.horizontal")
                Text("Practice")
            }
        }
        .navigationTitle(team.name ?? "Team")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Switch Team") {
                    selectionService.clearSelection()
                    dismiss()
                }
            }
        }
        .onAppear {
            print("📱 TeamWorkspaceView appeared at: \(Date())")
            athleteViewModel.setTeam(team)
            teamDataService.loadDataForTeam(team)
        }
    }
}

private struct RoutineTab: View {
    let team: Team
    let routine: Routine?
    @ObservedObject var routineViewModel: RoutineViewModel
    @ObservedObject var skillViewModel: SkillViewModel

    var body: some View {
        NavigationStack {
            if let routine = routine {
                FlexibleRoutineView(routine: routine)
                    .environmentObject(skillViewModel)
            } else {
                noRoutineView
            }
        }
    }

    private var noRoutineView: some View {
        VStack(spacing: 24) {
            Image(systemName: "list.bullet.rectangle")
                .font(.system(size: 64))
                .foregroundColor(.secondary.opacity(0.7))

            VStack(spacing: 8) {
                Text("No Routine Yet")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)

                Text("Create a routine to start building your team's performance")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }

            Button(action: {
                Task {
                    await routineViewModel.addRoutine(to: team)
                }
            }) {
                Label("Create Routine", systemImage: "plus")
                    .font(.headline)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding(.vertical, 48)
        .padding(.horizontal)
    }
}

private struct TeamOverviewTab: View {
    let team: Team
    let athletes: [Athlete]
    let sessionCount: Int

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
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
                                value: "\(athletes.count)",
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
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Quick Actions")
                            .font(.headline)
                            .padding(.horizontal)
                        LazyVGrid(columns: [
                            GridItem(.flexible()),
                            GridItem(.flexible())
                        ], spacing: 12) {
                            if let routine = team.routine {
                                NavigationLink(destination: FlexibleRoutineView(routine: routine)) {
                                    QuickActionCardContent(
                                        title: "View Routine",
                                        icon: "list.bullet.rectangle",
                                        color: .orange,
                                        isEnabled: true
                                    )
                                }
                                .buttonStyle(PlainButtonStyle())
                            } else {
                                QuickActionCardContent(
                                    title: "View Routine",
                                    icon: "list.bullet.rectangle",
                                    color: .orange,
                                    isEnabled: false
                                )
                            }
                            
                            NavigationLink(destination: PracticeTrackerView(team: team)) {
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
                .padding()
            }
            .navigationTitle("Overview")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

private struct TeamAthletesTab: View {
    let team: Team
    let athletes: [Athlete]
    @EnvironmentObject var athleteViewModel: AthleteViewModel

    var body: some View {
        NavigationStack {
            List {
                if athletes.isEmpty {
                    EmptyStateView(
                        systemImage: "person.3",
                        title: "No athletes yet",
                        message: "Add athletes to build your roster",
                        actionTitle: "Add Athlete"
                    ) {
                        athleteViewModel.prepareForAddAthlete()
                        athleteViewModel.showingAddAthlete = true
                    }
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                } else {
                    ForEach(athletes, id: \.objectID) { athlete in
                        AthleteRowView(name: athlete.name ?? "Unnamed Athlete")
                    }
                    .onDelete(perform: deleteAthletes)
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Athletes (\(athletes.count))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add Athlete") {
                        athleteViewModel.prepareForAddAthlete()
                        athleteViewModel.showingAddAthlete = true
                    }
                }
            }
            .sheet(isPresented: $athleteViewModel.showingAddAthlete) {
                AddAthleteView(team: team)
                    .environmentObject(athleteViewModel)
            }
        }
    }

    private func deleteAthletes(offsets: IndexSet) {
        Task {
            for index in offsets {
                await athleteViewModel.deleteAthlete(athletes[index])
            }
        }
    }
}

private struct QuickActionCardContent: View {
    let title: String
    let icon: String
    let color: Color
    let isEnabled: Bool

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(isEnabled ? color : .gray)
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundColor(isEnabled ? .primary : .secondary)
                .multilineTextAlignment(.center)
        }
        .frame(height: 80)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.gray.opacity(0.1))
        )
        .opacity(isEnabled ? 1.0 : 0.6)
    }
}

private struct TeamStatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(color)
            Text(value)
                .font(.headline.weight(.semibold))
                .foregroundColor(.primary)
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.gray.opacity(0.1))
        )
    }
}

private struct AthleteRowView: View {
    let name: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "person.circle.fill")
                .font(.title2)
                .foregroundColor(.blue)
            Text(name)
                .font(.body)
            Spacer()
        }
        .padding(.vertical, 4)
    }
}

private struct TeamWorkspacePreview: View {
    let context: NSManagedObjectContext
    let team: Team

    init() {
        let ctx = PersistenceController.preview.container.viewContext
        self.context = ctx
        let team = Team(context: ctx)
        team.id = UUID()
        team.name = "Sample Team"
        team.level = 1
        team.createdDate = Date()
        self.team = team
    }

    var body: some View {
        TeamWorkspaceView(team: team)
            .environment(\.managedObjectContext, context)
    }
}

#Preview {
    TeamWorkspacePreview()
}
