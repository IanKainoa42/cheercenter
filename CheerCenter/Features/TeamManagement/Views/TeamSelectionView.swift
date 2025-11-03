//
//  TeamSelectionView.swift
//  CheerCenter
//
//

import CoreData
import Foundation
import SwiftUI

struct TeamSelectionView: View {
    let onTeamSelected: (Team) -> Void
    @StateObject private var teamDataService = TeamService()
    @State private var activeSheet: SheetType?
    @State private var teamToDelete: Team?
    @State private var showingDeleteConfirmation = false
    
    @FetchRequest private var teams: FetchedResults<Team>
    
    init(onTeamSelected: @escaping (Team) -> Void) {
        self.onTeamSelected = onTeamSelected
        
        // Guard against FetchRequest initialization during tests
        let request = TestConfig.kIsRunningTests ? NSPredicate(value: false) : nil
        self._teams = FetchRequest<Team>(
            entity: Team.entity(),
            sortDescriptors: [NSSortDescriptor(keyPath: \Team.name, ascending: true)],
            predicate: request
        )
    }
    
    private enum SheetType: Identifiable {
        case addTeam
        case editTeam(Team)
        
        var id: String {
            switch self {
            case .addTeam:
                return "addTeam"
            case .editTeam(let team):
                return "editTeam-\(team.objectID.uriRepresentation().absoluteString)"
            }
        }
    }
    
    var body: some View {
        // The main content is wrapped in a NavigationStack with a toolbar
        NavigationStack { selectionContent }
        .navigationTitle("Select Team")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Add Team") { activeSheet = .addTeam }
            }
        }
        .fixNavigationBarConstraints()
        .sheet(item: $activeSheet) { sheetType in
            switch sheetType {
            case .addTeam:
                AddTeamView.addTeam {
                    activeSheet = nil
                }
            case .editTeam(let team):
                AddTeamView.editTeam(team: team) {
                    activeSheet = nil
                }
                .environment(\.managedObjectContext, teamDataService.context)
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
                        do {
                            try teamDataService.deleteTeam(team)
                        } catch {
                            print("Error deleting team: \(error)")
                        }
                    }
                }
            }
        } message: {
            Text("Are you sure you want to delete this team? This action cannot be undone.")
        }
    }

    @ViewBuilder private var selectionContent: some View {
        if teams.isEmpty {
            EmptyStateView(
                systemImage: "person.3.fill",
                title: "No teams yet",
                message: "Create your first cheer team to get started",
                actionTitle: "Create First Team"
            ) {
                activeSheet = .addTeam
            }
        } else {
            List {
                ForEach(teams, id: \.id) { team in
                    TeamSelectionRowView(team: team) {
                        onTeamSelected(team)
                    }
                    .listRowSeparator(.hidden)
                    .contextMenu {
                        Button("Edit Team") {
                            // Delay the action to avoid context menu interaction warnings
                            DispatchQueue.main.async {
                                activeSheet = .editTeam(team)
                            }
                        }
                        Button("Delete Team", role: .destructive) {
                            // Delay the action to avoid context menu interaction warnings
                            DispatchQueue.main.async {
                                teamToDelete = team
                                showingDeleteConfirmation = true
                            }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
        }
    }
}

/// Lightweight team row for selection
private struct TeamSelectionRowView: View {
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
                    .fill(Color(UIColor.secondarySystemBackground))
            )
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Team: \(team.name ?? "Unnamed Team")")
        .accessibilityHint("Double tap to select this team for focused analysis")
    }
}

#Preview {
    // Use the test stack and mock factory for a rich, isolated preview
    let context = SharedTestCoreDataStack.shared.managedObjectContext
    let factory = MockDataFactory(context: context)
    
    // Create some sample teams for the preview
    _ = factory.createTeam(name: "Chaos")
    _ = factory.createTeam(name: "Rogue")
    _ = factory.createTeam(name: "Senior Smack")
    factory.saveContext()

    return TeamSelectionView(onTeamSelected: { _ in print("Team selected in preview") })
        .environment(\.managedObjectContext, context)
}
