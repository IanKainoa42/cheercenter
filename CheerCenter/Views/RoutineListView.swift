import SwiftUI
import CoreData

struct RoutineListView: View {
    let team: Team
    @StateObject private var routineViewModel = RoutineViewModel()
    
    @FetchRequest private var sections: FetchedResults<Section>
    
    init(team: Team) {
        self.team = team
        self._sections = FetchRequest<Section>(
            sortDescriptors: [NSSortDescriptor(keyPath: \Section.order, ascending: true)],
            predicate: NSPredicate(format: "routine.team == %@", team)
        )
    }
    
    var body: some View {
        VStack {
            if let routine = team.routine {
                // Team has a routine - show it
                NavigationLink(destination: RoutineDetailView(routine: routine)) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Routine")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        Text("\(sections.count) sections")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        Text("Tap to edit routine")
                            .font(.caption)
                            .foregroundColor(.blue)
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                }
                .buttonStyle(PlainButtonStyle())
            } else {
                // No routine - show create option
                VStack(spacing: 20) {
                    Image(systemName: "list.bullet.rectangle")
                        .font(.system(size: 60))
                        .foregroundColor(.secondary)
                    
                    Text("No routine yet")
                        .font(.title2)
                        .foregroundColor(.secondary)
                    
                    Text("Create your team's routine to start building")
                        .font(.body)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                    
                    Button("Create Routine") {
                        routineViewModel.showingAddRoutine = true
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()
            }
        }
        .navigationTitle("Routine")
        .sheet(isPresented: $routineViewModel.showingAddRoutine) {
            AddRoutineView(team: team)
                .environmentObject(routineViewModel)
        }
    }
}

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let team = Team(context: context)
    team.id = UUID()
    team.name = "Sample Team"
    team.createdDate = Date()
    return RoutineListView(team: team)
}
