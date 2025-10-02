import SwiftUI
import CoreData

struct TeamSelectionView: View {
    @StateObject private var teamDataService = TeamDataService()
    @StateObject private var selectionService = TeamManager.shared
    @State private var showingAddTeam = false
    @State private var showingEditTeam = false
    @State private var editingTeam: Team?
    
    @FetchRequest private var teams: FetchedResults<Team>
    
    init() {
        // Guard against FetchRequest initialization during tests
        guard !isRunningTests else {
            // Create an empty fetch request that will never execute
            self._teams = FetchRequest(
                sortDescriptors: [],
                predicate: NSPredicate(value: false)
            )
            return
        }
        
        self._teams = CoreDataRequestBuilder.createTeamFetchRequest()
    }
    
    var body: some View {
        NavigationStack {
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
                    ForEach(Array(teams.enumerated()), id: \.offset) { index, team in
                        TeamSelectionRow(team: team) {
                            selectionService.setTeam(team)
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
                    Text(safeTeamName)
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
    
    /// Safely gets the team name, handling potential Core Data issues
    private var safeTeamName: String {
        // Use CoreDataSafetyUtils to safely access the team name
        return CoreDataSafetyUtils.safeAccessRelationship {
            team.name ?? "Unnamed Team"
        } ?? "Unnamed Team"
    }
}

#Preview {
    TeamSelectionView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
