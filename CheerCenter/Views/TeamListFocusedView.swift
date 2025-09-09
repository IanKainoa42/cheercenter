import SwiftUI
import CoreData

struct TeamListFocusedView: View {
    @EnvironmentObject var teamViewModel: TeamViewModel
    
    // Only fetch teams - no athlete data loaded at this level
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Team.createdDate, ascending: false)],
        animation: .default)
    private var teams: FetchedResults<Team>
    
    var body: some View {
        NavigationView {
            VStack {
                if teams.isEmpty {
                    VStack(spacing: 20) {
                        Image(systemName: "person.3.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.secondary)
                        
                        Text("No teams yet")
                            .font(.title2)
                            .foregroundColor(.secondary)
                        
                        Text("Create your first team to get started")
                            .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                        
                        Button("Create First Team") {
                            teamViewModel.showingAddTeam = true
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding()
                } else {
                    List {
                        ForEach(teams, id: \.id) { team in
                            NavigationLink(destination: TeamFocusedView(team: team)) {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(team.name ?? "Unnamed Team")
                                            .font(.headline)
                                        
                                        Spacer()
                                        
                                        Text("Level \(team.level)")
                                            .font(.caption)
                                            .foregroundColor(.blue)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4)
                                            .background(Color.blue.opacity(0.1))
                                            .cornerRadius(6)
                                    }
                                    
                                    Text("\(team.athletes?.count ?? 0) athletes")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                .padding(.vertical, 2)
                            }
                            .contextMenu {
                                Button("Edit Team") {
                                    teamViewModel.editTeam(team)
                                }
                                
                                Button("Delete Team", role: .destructive) {
                                    teamViewModel.deleteTeam(team)
                                }
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button("Edit") {
                                    teamViewModel.editTeam(team)
                                }
                                .tint(.blue)
                                
                                Button("Delete") {
                                    teamViewModel.deleteTeam(team)
                                }
                                .tint(.red)
                            }
                        }
                        .onDelete(perform: deleteTeams)
                    }
                }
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
            .sheet(isPresented: $teamViewModel.showingEditTeam) {
                EditTeamView()
                    .environmentObject(teamViewModel)
            }
        }
    }
    
    private func deleteTeams(offsets: IndexSet) {
        for index in offsets {
            teamViewModel.deleteTeam(teams[index])
        }
    }
}

#Preview {
    TeamListFocusedView()
        .environmentObject(TeamViewModel())
}
