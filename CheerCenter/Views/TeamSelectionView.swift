import SwiftUI
import CoreData
import Foundation

struct TeamSelectionView: View {
    @EnvironmentObject var appState: AppStateManager
    @StateObject private var teamDataService = TeamDataService()
    @State private var showingSheet = false
    @State private var sheetType: SheetType = .addTeam
    @State private var teamToDelete: Team?
    @State private var showingDeleteConfirmation = false
    
    private enum SheetType {
        case addTeam
        case editTeam(Team)
    }
    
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
                    sheetType = .addTeam
                    showingSheet = true
                }
            } else {
                List {
                    ForEach(teams, id: \.id) { team in
                        TeamSelectionRow(team: team) {
                            appState.selectTeam(team)
                        }
                        .listRowSeparator(.hidden)
                        .contextMenu {
                            Button("Edit Team") {
                                sheetType = .editTeam(team)
                                showingSheet = true
                            }
                            Button("Delete Team", role: .destructive) {
                                teamToDelete = team
                                showingDeleteConfirmation = true
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .navigationTitle("Select Team")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Add Team") {
                    sheetType = .addTeam
                    showingSheet = true
                }
            }
        }
        .sheet(isPresented: $showingSheet) {
            switch sheetType {
            case .addTeam:
                AddTeamView.addTeam {
                    showingSheet = false
                }
            case .editTeam(let team):
                AddTeamView.editTeam(team: team) {
                    showingSheet = false
                }
            }
        }
        .confirmationDialog(
            "Delete Team",
            isPresented: $showingDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete Team", role: .destructive) {
                if let team = teamToDelete {
                    Task {
                        await teamDataService.deleteTeam(team)
                    }
                }
            }
        } message: {
            Text("Are you sure you want to delete this team? This action cannot be undone.")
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
                    
                    Text("Tap to select team")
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
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Team: \(team.name ?? "Unnamed Team")")
        .accessibilityHint("Double tap to select this team for focused analysis")
    }
}

#Preview {
    TeamSelectionView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}