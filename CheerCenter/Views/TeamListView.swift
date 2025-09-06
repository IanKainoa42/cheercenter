import SwiftUI

struct TeamListView: View {
    @EnvironmentObject var teamViewModel: TeamViewModel
    
    var body: some View {
        List {
            ForEach(teamViewModel.teams, id: \.id) { team in
                NavigationLink(destination: TeamDetailView(team: team)) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(team.name)
                            .font(.headline)
                        Text("\(team.athletesArray.count) athletes")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .onDelete(perform: deleteTeams)
        }
        .navigationTitle("Teams")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Add Team") {
                    teamViewModel.showingAddTeam = true
                }
            }
        }
        .sheet(isPresented: $teamViewModel.showingAddTeam) {
            AddTeamView()
                .environmentObject(teamViewModel)
        }
    }
    
    private func deleteTeams(offsets: IndexSet) {
        for index in offsets {
            teamViewModel.deleteTeam(teamViewModel.teams[index])
        }
    }
}

#Preview {
    TeamListView()
        .environmentObject(TeamViewModel())
}
