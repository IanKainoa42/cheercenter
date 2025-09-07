import SwiftUI
import CoreData

struct TeamFocusedView: View {
    let team: NSManagedObject
    @StateObject private var athleteViewModel = AthleteViewModel()
    @StateObject private var stuntGroupViewModel = StuntGroupViewModel()
    
    @FetchRequest private var athletes: FetchedResults<NSManagedObject>
    
    init(team: NSManagedObject) {
        self.team = team
        // Only fetch athletes for this specific team - no other data loaded
        self._athletes = FetchRequest<NSManagedObject>(
            sortDescriptors: [NSSortDescriptor(key: "name", ascending: true)],
            predicate: NSPredicate(format: "team == %@", team)
        )
        // Set the team immediately in the view models
        self._athleteViewModel = StateObject(wrappedValue: {
            let vm = AthleteViewModel()
            vm.setTeam(team)
            return vm
        }())
        self._stuntGroupViewModel = StateObject(wrappedValue: {
            let vm = StuntGroupViewModel()
            // Note: StuntGroupViewModel expects Team type, but we're using NSManagedObject temporarily
            // vm.setTeam(team)
            return vm
        }())
    }
    
    var body: some View {
        TabView {
            // Athletes Tab
            NavigationView {
                VStack {
                    // Team Header
                    VStack(spacing: 8) {
                        Text(team.value(forKey: "name") as? String ?? "Unnamed Team")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                            .multilineTextAlignment(.center)
                        
                        Text("\(athletes.count) athletes")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .padding()
                    .background(Color(UIColor.systemGray6))
                    .cornerRadius(12)
                    .padding(.horizontal)
                    
                    // Athletes List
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
                        List {
                            ForEach(athletes, id: \.objectID) { athlete in
                                HStack {
                                    Image(systemName: "person.circle.fill")
                                        .font(.title2)
                                        .foregroundColor(.blue)
                                    
                                    Text(athlete.value(forKey: "name") as? String ?? "Unnamed Athlete")
                                        .font(.body)
                                    
                                    Spacer()
                                }
                                .padding(.vertical, 4)
                            }
                            .onDelete(perform: deleteAthletes)
                        }
                        .listStyle(PlainListStyle())
                    }
                }
                .navigationTitle("Athletes")
                .navigationBarTitleDisplayMode(.inline)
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
            .tabItem {
                Image(systemName: "person.3")
                Text("Athletes")
            }
            
            // Stunt Groups Tab
            StuntGroupManagementView(team: team)
                .environmentObject(stuntGroupViewModel)
                .tabItem {
                    Image(systemName: "person.3.fill")
                    Text("Stunt Groups")
                }
            
            // Routine Tab
            RoutineListView(team: team)
                .tabItem {
                    Image(systemName: "list.bullet.rectangle")
                    Text("Routine")
                }
        }
    }
    
    private func deleteAthletes(offsets: IndexSet) {
        for index in offsets {
            athleteViewModel.deleteAthlete(athletes[index])
        }
    }
}


#Preview {
    let context = PersistenceController.shared.container.viewContext
    let team = NSManagedObject(context: context)
    team.setValue(UUID(), forKey: "id")
    team.setValue("Sample Team", forKey: "name")
    team.setValue(Date(), forKey: "createdDate")
    return TeamFocusedView(team: team)
}
