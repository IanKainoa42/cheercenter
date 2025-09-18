import SwiftUI
import CoreData

struct TeamWorkspaceView: View {
    let team: Team
    @Environment(\.dismiss) private var dismiss
    @StateObject private var selectionService = TeamSelectionService.shared
    @FetchRequest private var athletes: FetchedResults<Athlete>
    @FetchRequest private var practiceSessions: FetchedResults<PracticeSession>
    @StateObject private var athleteViewModel = AthleteViewModel()
    @StateObject private var skillViewModel = SkillViewModel()

    init(team: Team) {
        self.team = team
        self._athletes = FetchRequest<Athlete>(
            sortDescriptors: [NSSortDescriptor(key: "name", ascending: true)],
            predicate: NSPredicate(format: "team == %@", team)
        )
        self._practiceSessions = FetchRequest<PracticeSession>(
            sortDescriptors: [NSSortDescriptor(keyPath: \PracticeSession.date, ascending: false)],
            predicate: NSPredicate(format: "team == %@", team)
        )
    }

    var body: some View {
        NavigationStack {
            TabView {
                NavigationStack {
                    TeamOverviewTab(
                        team: team,
                        athletes: Array(athletes),
                        sessionCount: practiceSessions.count
                    )
                }
                .tabItem {
                    Image(systemName: "house.fill")
                    Text("Overview")
                }

                NavigationStack {
                    TeamAthletesTab(team: team, athletes: Array(athletes))
                        .environmentObject(athleteViewModel)
                }
                .tabItem {
                    Image(systemName: "person.3")
                    Text("Athletes")
                }

                NavigationStack {
                    RoutineListView(team: team)
                        .environmentObject(skillViewModel)
                }
                .tabItem {
                    Image(systemName: "list.bullet.rectangle")
                    Text("Routine")
                }

                NavigationStack {
                    PracticeTrackerView(team: team)
                }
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
        }
        .onAppear {
            athleteViewModel.setTeam(team)
        }
    }
}

private struct TeamOverviewTab: View {
    let team: Team
    let athletes: [Athlete]
    let sessionCount: Int
    @State private var quickAction: QuickAction? = nil

    enum QuickAction: Identifiable {
        case viewRoutine, practiceTracker, addAthletes, routineScoring
        var id: Int { hashValue }
    }

    var body: some View {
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
                        .fill(Color(.secondarySystemBackground))
                )
                VStack(alignment: .leading, spacing: 12) {
                    Text("Quick Actions")
                        .font(.headline)
                        .padding(.horizontal)
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 12) {
                        QuickActionCard(
                            title: "View Routine",
                            icon: "list.bullet.rectangle",
                            color: .orange,
                            isEnabled: team.routine != nil,
                            action: { quickAction = .viewRoutine }
                        )
                        QuickActionCard(
                            title: "Practice Tracker",
                            icon: "chart.bar.doc.horizontal",
                            color: .green,
                            isEnabled: true,
                            action: { quickAction = .practiceTracker }
                        )
                        QuickActionCard(
                            title: "Add Athletes",
                            icon: "person.badge.plus",
                            color: .blue,
                            isEnabled: true,
                            action: { quickAction = .addAthletes }
                        )
                        QuickActionCard(
                            title: "Routine Scoring",
                            icon: "star.circle",
                            color: .purple,
                            isEnabled: team.routine != nil,
                            action: { quickAction = .routineScoring }
                        )
                    }
                    .padding(.horizontal)
                }
            }
            .padding()
        }
        .navigationTitle("Overview")
        .navigationBarTitleDisplayMode(.inline)
        .alert(item: $quickAction) { action in
            switch action {
            case .viewRoutine:
                return Alert(title: Text("View Routine"), message: Text("Routine view action triggered."), dismissButton: .default(Text("OK")))
            case .practiceTracker:
                return Alert(title: Text("Practice Tracker"), message: Text("Practice tracker action triggered."), dismissButton: .default(Text("OK")))
            case .addAthletes:
                return Alert(title: Text("Add Athletes"), message: Text("Add athletes action triggered."), dismissButton: .default(Text("OK")))
            case .routineScoring:
                return Alert(title: Text("Routine Scoring"), message: Text("Routine scoring action triggered."), dismissButton: .default(Text("OK")))
            }
        }
    }
}

private struct TeamAthletesTab: View {
    let team: Team
    let athletes: [Athlete]
    @EnvironmentObject var athleteViewModel: AthleteViewModel

    var body: some View {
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

    private func deleteAthletes(offsets: IndexSet) {
        for index in offsets {
            athleteViewModel.deleteAthlete(athletes[index])
        }
    }
}

private struct QuickActionCard: View {
    let title: String
    let icon: String
    let color: Color
    let isEnabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: {
            if isEnabled { action() }
        }) {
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
                    .fill(Color(.tertiarySystemBackground))
            )
            .opacity(isEnabled ? 1.0 : 0.6)
        }
        .buttonStyle(PlainButtonStyle())
        .disabled(!isEnabled)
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
                .fill(Color(.tertiarySystemBackground))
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
