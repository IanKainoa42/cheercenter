import SwiftUI
import CoreData
import Foundation
import UIKit

struct TeamFocusedView: View {
    let team: Team
    @StateObject private var athleteViewModel = AthleteViewModel()
    @StateObject private var stuntGroupViewModel = StuntGroupViewModel()
    
    @FetchRequest private var athletes: FetchedResults<Athlete>
    
    init(team: Team) {
        self.team = team
        // Only fetch athletes for this specific team - no other data loaded
        self._athletes = FetchRequest<Athlete>(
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
            vm.setTeam(team)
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
                        Text(team.name ?? "Unnamed Team")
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
                        VStack(spacing: 24) {
                            Image(systemName: "person.3")
                                .font(.system(size: 64))
                                .foregroundColor(.secondary.opacity(0.7))

                            VStack(spacing: 8) {
                                Text("No athletes yet")
                                    .font(.title2)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.primary)

                                Text("Add athletes to build your roster and get started with your team")
                                    .font(.body)
                                    .foregroundColor(.secondary)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal, 32)
                            }

                            Button(action: {
                                athleteViewModel.showingAddAthlete = true
                            }) {
                                Label("Add First Athlete", systemImage: "plus")
                                    .font(.headline)
                                    .padding(.horizontal, 24)
                                    .padding(.vertical, 12)
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.large)
                        }
                        .padding(.vertical, 48)
                        .padding(.horizontal)
                    } else {
                        List {
                            ForEach(athletes, id: \.objectID) { athlete in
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
            NavigationView {
                StuntGroupManagementView(team: team)
                    .environmentObject(stuntGroupViewModel)
            }
                .tabItem {
                    Image(systemName: "person.3.fill")
                    Text("Stunt Groups")
                }
            
            // Routine Tab
            NavigationView {
                RoutineListView(team: team)
            }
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
    let team = Team(context: context)
    team.id = UUID()
    team.name = "Sample Team"
    team.createdDate = Date()
    return TeamFocusedView(team: team)
}
