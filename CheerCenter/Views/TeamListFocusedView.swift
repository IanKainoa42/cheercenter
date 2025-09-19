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
        NavigationStack {
            Group {
                if teams.isEmpty {
                    EmptyStateView(
                        systemImage: "person.3.fill",
                        title: "No teams yet",
                        message: "Create your first cheer team to start organizing athletes and routines",
                        actionTitle: "Create First Team"
                    ) {
                        teamViewModel.prepareForAddTeam()
                        teamViewModel.showingAddTeam = true
                    }
                } else {
                    List {
                        ForEach(teams, id: \.objectID) { team in
                            NavigationLink(destination: TeamFocusedView(team: team)) {
                                TeamRowView(team: team)
                            }
                            .listRowSeparator(.hidden)
                            .contextMenu {
                                Button("Edit Team") {
                                    teamViewModel.editTeam(team)
                                }

                                Button("Delete Team", role: .destructive) {
                                    Task {
                                        await teamViewModel.deleteTeam(team)
                                    }
                                }
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button("Edit") {
                                    teamViewModel.editTeam(team)
                                }
                                .tint(.blue)

                                Button("Delete") {
                                    Task {
                                        await teamViewModel.deleteTeam(team)
                                    }
                                }
                                .tint(.red)
                            }
                        }
                        .onDelete(perform: deleteTeams)
                    }
                    .listStyle(.insetGrouped)
                    .scrollContentBackground(.hidden)
                }
            }
            .navigationTitle("Teams")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add Team") {
                        teamViewModel.prepareForAddTeam()
                        teamViewModel.showingAddTeam = true
                    }
                }
            }
            .sheet(isPresented: $teamViewModel.showingAddTeam) {
                AddTeamView()
                    .environmentObject(teamViewModel)
            }
            .sheet(isPresented: $teamViewModel.showingEditTeam) {
                if let editingTeam = teamViewModel.editingTeam {
                    AddTeamView.editTeam(team: editingTeam) {
                        teamViewModel.showingEditTeam = false
                        teamViewModel.editingTeam = nil
                    }
                }
            }
        }
    }
    
    private func deleteTeams(offsets: IndexSet) {
        Task {
            for index in offsets {
                await teamViewModel.deleteTeam(teams[index])
            }
        }
    }
}

#Preview {
    TeamListFocusedView()
        .environmentObject(TeamViewModel())
}

private struct TeamRowView: View {
    let team: Team

    private var athleteCount: Int {
        team.athletes?.count ?? 0
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(team.name ?? "Unnamed Team")
                    .font(.headline)

                Spacer(minLength: 12)

                LevelBadge(level: Int(team.level))
            }

            Text("\(athleteCount) athlete\(athleteCount == 1 ? "" : "s")")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
    }
}
