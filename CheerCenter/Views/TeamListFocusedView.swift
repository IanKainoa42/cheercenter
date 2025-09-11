import SwiftUI
import CoreData
import Foundation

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
                    VStack(spacing: 24) {
                        Image(systemName: "person.3.fill")
                            .font(.system(size: 64))
                            .foregroundColor(.secondary.opacity(0.7))

                        VStack(spacing: 8) {
                            Text("No teams yet")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(.primary)

                            Text("Create your first cheer team to start organizing athletes and routines")
                                .font(.body)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 32)
                        }

                        Button(action: {
                            teamViewModel.showingAddTeam = true
                        }) {
                            Label("Create First Team", systemImage: "plus")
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
                            .onAppear {
                                // Ensure context menu is properly initialized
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
            .navigationBarTitleDisplayMode(.large)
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
