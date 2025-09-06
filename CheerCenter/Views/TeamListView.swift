import SwiftUI
import CoreData

struct TeamListView: View {
    @EnvironmentObject var teamViewModel: TeamViewModel
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Team.createdDate, ascending: false)],
        animation: .default)
    private var teams: FetchedResults<Team>
    
    var body: some View {
        List {
            ForEach(teams, id: \.id) { team in
                NavigationLink(destination: TeamFocusedView(team: team)) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(team.name ?? "Unnamed Team")
                            .font(.headline)
                        Text("\(team.athletes?.count ?? 0) athletes")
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
            teamViewModel.deleteTeam(teams[index])
        }
    }
}

#Preview {
    TeamListView()
        .environmentObject(TeamViewModel())
}
