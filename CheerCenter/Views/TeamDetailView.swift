import SwiftUI
import CoreData

struct TeamDetailView: View {
    let team: Team
    @StateObject private var athleteViewModel = AthleteViewModel()
    
    @FetchRequest private var athletes: FetchedResults<Athlete>
    
    init(team: Team) {
        self.team = team
        // Only fetch athletes for this specific team
        self._athletes = FetchRequest<Athlete>(
            sortDescriptors: [NSSortDescriptor(keyPath: \Athlete.name, ascending: true)],
            predicate: NSPredicate(format: "team == %@", team)
        )
    }
    
    var body: some View {
        VStack {
            if athletes.isEmpty {
                VStack(spacing: 20) {
                    Image(systemName: "person.3")
                        .font(.system(size: 60))
                        .foregroundColor(.secondary)
                    
                    Text("No athletes yet")
                        .font(.title2)
                        .foregroundColor(.secondary)
                    
                    Text("Add athletes to build your roster")
                        .font(.body)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                    
                    Button("Add First Athlete") {
                        athleteViewModel.showingAddAthlete = true
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()
            } else {
                AthleteListView(team: team)
                    .environmentObject(athleteViewModel)
            }
        }
        .navigationTitle(team.name ?? "Team")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Add Athlete") {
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

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let team = Team(context: context)
    team.id = UUID()
    team.name = "Sample Team"
    team.createdDate = Date()
    return TeamDetailView(team: team)
}
