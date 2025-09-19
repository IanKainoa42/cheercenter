import SwiftUI
import CoreData

struct TeamFocusedView: View {
    let team: Team
    @StateObject private var athleteViewModel = AthleteViewModel()
    @StateObject private var stuntGroupViewModel = StuntGroupViewModel()
    @StateObject private var skillViewModel = SkillViewModel()
    
    // Lazy-loaded athletes - only fetch when Athletes tab is accessed
    @State private var athletes: [Athlete] = []
    @State private var athletesLoaded = false
    
    init(team: Team) {
        self.team = team
        // Set the team immediately in the view models
        self._athleteViewModel = StateObject(wrappedValue: {
            let vm = AthleteViewModel()
            vm.setTeam(team)
            return vm
        }())
        self._stuntGroupViewModel = StateObject(wrappedValue: {
            let vm = StuntGroupViewModel()
            vm.setTeam(team)
            return vm
        }())
    }
    
    private func loadAthletesIfNeeded() {
        guard !athletesLoaded else { return }
        athletesLoaded = true
        
        DispatchQueue.global(qos: .userInitiated).async {
            // Fetch athletes in background
            let context = PersistenceController.shared.container.viewContext
            let request = NSFetchRequest<Athlete>(entityName: "Athlete")
            request.predicate = NSPredicate(format: "team == %@", team)
            request.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
            
            do {
                let fetchedAthletes = try context.fetch(request)
                DispatchQueue.main.async {
                    self.athletes = fetchedAthletes
                }
            } catch {
                // Failed to fetch athletes: \(error)
            }
        }
    }
    
    var body: some View {
        TabView {
            // Athletes Tab
            NavigationStack {
                List {
                    SwiftUI.Section {
                        TeamOverviewHeader(team: team, athleteCount: athletes.count)
                            .listRowInsets(EdgeInsets(top: 20, leading: 16, bottom: 12, trailing: 16))
                            .listRowBackground(Color.clear)
                    }
                    .listSectionSeparator(.hidden)

                    if athletes.isEmpty && athletesLoaded {
                        SwiftUI.Section {
                            EmptyStateView(
                                systemImage: "person.3",
                                title: "No athletes yet",
                                message: "Add athletes to build your roster and get started with your team",
                                actionTitle: "Add Athlete"
                            ) {
                                athleteViewModel.prepareForAddAthlete()
                                athleteViewModel.showingAddAthlete = true
                            }
                        }
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                        .listSectionSeparator(.hidden)
                    } else if !athletesLoaded {
                        SwiftUI.Section {
                            HStack {
                                ProgressView()
                                    .scaleEffect(0.8)
                                Text("Loading athletes...")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                        }
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                        .listSectionSeparator(.hidden)
                    } else {
                        SwiftUI.Section {
                            ForEach(athletes, id: \.objectID) { athlete in
                                AthleteRowView(name: athlete.name ?? "Unnamed Athlete")
                            }
                            .onDelete(perform: deleteAthletes)
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .navigationTitle("Athletes")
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
                .onAppear {
                    loadAthletesIfNeeded()
                }
            }
            .tabItem {
                Image(systemName: "person.3")
                Text("Athletes")
            }

            // Routine Tab
            NavigationStack {
                RoutineListView(team: team)
                    .environmentObject(skillViewModel)
            }
                .tabItem {
                    Image(systemName: "list.bullet.rectangle")
                    Text("Routine")
                }

            // Practice Tab
            NavigationStack {
                PracticeTrackerView(team: team)
            }
            .tabItem {
                Image(systemName: "chart.bar.doc.horizontal")
                Text("Practice")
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

private struct TeamOverviewHeader: View {
    let team: Team
    let athleteCount: Int

    private var athleteLabel: String {
        "\(athleteCount) athlete\(athleteCount == 1 ? "" : "s")"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                Text(team.name ?? "Unnamed Team")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .multilineTextAlignment(.leading)

                Spacer(minLength: 16)

                LevelBadge(
                    level: Int(team.level),
                    font: .callout.weight(.semibold),
                    horizontalPadding: 12,
                    verticalPadding: 6
                )
            }

            Text(athleteLabel)
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(.secondarySystemBackground))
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
                .accessibilityHidden(true)

            Text(name)
                .font(.body)

            Spacer()
        }
        .padding(.vertical, 4)
    }
}


#Preview {
    let context = PersistenceController.shared.container.viewContext
    let team = Team(context: context)
    team.id = UUID()
    team.name = "Sample Team"
    team.createdDate = Date()
    return TeamFocusedView(team: team)
}
