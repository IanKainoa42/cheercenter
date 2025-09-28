import SwiftUI
import CoreData

struct TeamSelectionView: View {
    @StateObject private var teamDataService = TeamDataService()
    @StateObject private var selectionService = TeamSelectionService.shared
    @State private var showingAddTeam = false
    @State private var showingEditTeam = false
    @State private var editingTeam: Team?
    
    // Only fetch basic team info - no relationships loaded
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Team.name, ascending: true)],
        animation: .default
    ) private var teams: FetchedResults<Team>
    
    var body: some View {
        NavigationStack {
            Group {
                if teams.isEmpty {
                    EmptyStateView(
                        systemImage: "person.3.fill",
                        title: "No teams yet",
                        message: "Create your first cheer team to get started",
                        actionTitle: "Create First Team"
                    ) {
                        showingAddTeam = true
                    }
                } else {
                    List {
                        ForEach(teams, id: \.objectID) { team in
                            TeamSelectionRow(team: team) {
                                selectionService.selectTeam(team)
                            }
                            .listRowSeparator(.hidden)
                            .contextMenu {
                                Button("Edit Team") {
                                    editingTeam = team
                                    showingEditTeam = true
                                }
                                Button("Delete Team", role: .destructive) {
                                    Task {
                                        await teamDataService.deleteTeam(team)
                                    }
                                }
                            }
                        }
                        .onDelete(perform: deleteTeams)
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Select Team")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add Team") {
                        showingAddTeam = true
                    }
                }
                #if DEBUG
                #endif
            }
            .sheet(isPresented: $showingAddTeam) {
                AddTeamView.addTeam {
                    showingAddTeam = false
                }
            }
            .sheet(isPresented: $showingEditTeam) {
                if let editingTeam = editingTeam {
                    AddTeamView.editTeam(team: editingTeam) {
                        showingEditTeam = false
                        self.editingTeam = nil
                    }
                }
            }
        }
    }
    
    private func deleteTeams(offsets: IndexSet) {
        Task {
            for index in offsets {
                await teamDataService.deleteTeam(teams[index])
            }
        }
    }
}

/// Lightweight team row for selection
private struct TeamSelectionRow: View {
    let team: Team
    let onSelect: () -> Void
    
    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 16) {
                // Team icon
                Image(systemName: "person.3.fill")
                    .font(.title2)
                    .foregroundColor(.blue)
                    .frame(width: 40, height: 40)
                    .background(Color.blue.opacity(0.1))
                    .clipShape(Circle())
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(team.name ?? "Unnamed Team")
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    Text("Tap to focus")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(.secondarySystemBackground))
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    TeamSelectionView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
