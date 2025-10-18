//
//  TeamSelectionView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation
import SwiftUI

struct TeamSelectionView: View {
    let onTeamSelected: (Team) -> Void
    @StateObject private var teamDataService = UnifiedTeamService()
    @State private var showingSheet = false
    @State private var sheetType: SheetType = .addTeam
    @State private var teamToDelete: Team?
    @State private var showingDeleteConfirmation = false
    
    init(onTeamSelected: @escaping (Team) -> Void) {
        self.onTeamSelected = onTeamSelected
        
        // Guard against FetchRequest initialization during tests
        guard !kIsRunningTests else {
            // Create an empty fetch request that will never execute
            self._teams = FetchRequest(
                sortDescriptors: [],
                predicate: NSPredicate(value: false)
            )
            return
        }
        
        self._teams = CoreDataRequestBuilder.createTeamFetchRequest()
    }
    
    private enum SheetType {
        case addTeam
        case editTeam(Team)
    }
    
    @FetchRequest private var teams: FetchedResults<Team>
    
    init() {
        // Guard against FetchRequest initialization during tests
        guard !kIsRunningTests else {
            // Create an empty fetch request that will never execute
            self._teams = FetchRequest(
                sortDescriptors: [],
                predicate: NSPredicate(value: false)
            )
            self.onTeamSelected = { _ in }
            return
        }
        
        self._teams = CoreDataRequestBuilder.createTeamFetchRequest()
        self.onTeamSelected = { _ in }
    }
    
    var body: some View {
        NavigationStack { selectionContent }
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
                sheetType = .addTeam
                showingSheet = true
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
                                sheetType = .editTeam(team)
                                showingSheet = true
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
    TeamSelectionView(onTeamSelected: { team in
        print("Selected team: \(team.name ?? "Unknown")")
    })
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
