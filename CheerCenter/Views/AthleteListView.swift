import SwiftUI
import CoreData

struct AthleteListView: View {
    @EnvironmentObject var athleteViewModel: AthleteViewModel
    let team: Team
    
    @FetchRequest private var athletes: FetchedResults<Athlete>
    
    init(team: Team) {
        self.team = team
        self._athletes = FetchRequest<Athlete>(
            sortDescriptors: [NSSortDescriptor(keyPath: \Athlete.name, ascending: true)],
            predicate: NSPredicate(format: "team == %@", team)
        )
    }
    
    var body: some View {
        List {
            ForEach(athletes, id: \.id) { athlete in
                HStack {
                    Image(systemName: "person.circle.fill")
                        .font(.title2)
                        .foregroundColor(.blue)
                    
                    Text(athlete.name ?? "Unnamed Athlete")
                        .font(.body)
                    
                    Spacer()
                }
                .padding(.vertical, 4)
            }
            .onDelete(perform: deleteAthletes)
        }
        .listStyle(PlainListStyle())
    }
    
    private func deleteAthletes(offsets: IndexSet) {
        for index in offsets {
            athleteViewModel.deleteAthlete(athletes[index])
        }
    }
}

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let team = Team(context: context)
    team.id = UUID()
    team.name = "Sample Team"
    team.createdDate = Date()
    return AthleteListView(team: team)
        .environmentObject(AthleteViewModel())
}
