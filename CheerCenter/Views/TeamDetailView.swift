import SwiftUI

struct TeamDetailView: View {
    let team: Team
    @StateObject private var athleteViewModel = AthleteViewModel()
    
    var body: some View {
        VStack {
            if athleteViewModel.athletes.isEmpty {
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
                AthleteListView()
                    .environmentObject(athleteViewModel)
            }
        }
        .navigationTitle(team.name)
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Add Athlete") {
                    athleteViewModel.showingAddAthlete = true
                }
            }
        }
        .sheet(isPresented: $athleteViewModel.showingAddAthlete) {
            AddAthleteView()
                .environmentObject(athleteViewModel)
        }
        .onAppear {
            athleteViewModel.setTeam(team)
        }
    }
}

#Preview {
    let context = CoreDataManager.shared.container.viewContext
    let team = Team(context: context, name: "Sample Team")
    return TeamDetailView(team: team)
}
