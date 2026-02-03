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
    @State private var showingSettings = false

    @FetchRequest private var teams: FetchedResults<Team>

    init(onTeamSelected: @escaping (Team) -> Void) {
        self.onTeamSelected = onTeamSelected

        // Guard against FetchRequest initialization during tests
        let request = TestConfig.kIsRunningTests ? NSPredicate(value: false) : nil
        self._teams = FetchRequest<Team>(
            entity: Team.entity(),
            sortDescriptors: [NSSortDescriptor(key: "name", ascending: true)],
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
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                selectionContent

                if !teams.isEmpty {
                    newTeamFAB
                }
            }
            .navigationTitle("Select Team")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    #if DEBUG
                        Button("Seed Data") {
                                Task {
                                    do {
                                        let seeder = SeedingService(
                                            context: teamDataService.context)
                                        let newTeamID = try await seeder.performSeeding()
                                        AppLogger.ui("Seeding completed successfully", level: .info)

                                        // Fetch and select the new team
                                        let request: NSFetchRequest<Team> = Team.fetchRequest()
                                        request.predicate = NSPredicate(
                                            format: "id == %@", newTeamID as CVarArg)

                                        if let team = try? teamDataService.context.fetch(request)
                                            .first {
                                            onTeamSelected(team)
                                        }
                                    } catch {
                                        AppLogger.error(
                                            "Seeding failed: \(error.localizedDescription)",
                                            category: .ui)
                                    }
                                }
                            }
                        #endif
                        Button {
                            activeSheet = .addTeam
                        } label: {
                            Label("New Team", systemImage: "plus")
                        }
                        .accessibilityLabel("New Team")
                        .accessibilityHint("Creates a new cheer team")

                        Button {
                            showingSettings = true
                        } label: {
                            Image(systemName: "gear")
                        }
                    }
                }
        }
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
        .sheet(isPresented: $showingSettings) {
            NavigationStack {
                SettingsView()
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
                            AppLogger.error(
                                "Error deleting team: \(error.localizedDescription)",
                                category: .ui)
                        }
                    }
                }
            }
        } message: {
            Text("Are you sure you want to delete this team? This action cannot be undone.")
        }
    }

    private var newTeamFAB: some View {
        Button {
            activeSheet = .addTeam
        } label: {
            HStack(spacing: AppConfiguration.UI.smallPadding) {
                Image(systemName: "plus")
                    .font(.body.weight(.bold))
                Text("New Team")
                    .fontWeight(.semibold)
            }
            .padding(.vertical, AppConfiguration.UI.smallPadding * 1.5)
            .padding(.horizontal, AppConfiguration.UI.mediumPadding)
            .background(AppConfiguration.Colors.primary)
            .foregroundColor(.white)
            .clipShape(Capsule())
            .shadow(
                color: AppConfiguration.UI.Shadow.color,
                radius: AppConfiguration.UI.Shadow.largeRadius,
                x: AppConfiguration.UI.Shadow.largeX,
                y: AppConfiguration.UI.Shadow.largeY
            )
        }
        .padding(AppConfiguration.UI.largePadding)
        .accessibilityLabel("New Team")
        .accessibilityHint("Creates a new cheer team")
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
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            teamToDelete = team
                            showingDeleteConfirmation = true
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }

                        Button {
                            activeSheet = .editTeam(team)
                        } label: {
                            Label("Edit", systemImage: "pencil")
                        }
                        .tint(.blue)
                    }
                    .contextMenu {
                        Button("Edit Team") {
                            // Use Task to avoid context menu interaction warnings
                            Task { @MainActor in
                                activeSheet = .editTeam(team)
                            }
                        }
                        Button("Delete Team", role: .destructive) {
                            // Use Task to avoid context menu interaction warnings
                            Task { @MainActor in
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
            HStack(spacing: AppConfiguration.UI.mediumPadding) {
                // Team icon
                Image(systemName: "person.3.fill")
                    .font(.title2)
                    .foregroundColor(.blue)
                    .frame(width: 40, height: 40)
                    .background(Color.blue.opacity(0.1))
                    .clipShape(Circle())

                VStack(alignment: .leading, spacing: AppConfiguration.UI.smallPadding / 2) {
                    Text(team.name ?? "Unnamed Team")
                        .font(.headline)
                        .foregroundColor(.primary)

                    if let division = team.division {
                        SecondaryLabel(text: "Level \(team.level) • \(division)")
                    } else {
                        SecondaryLabel(text: "Level \(team.level)")
                    }
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(AppConfiguration.UI.cardPadding)
            .background(
                RoundedRectangle(
                    cornerRadius: AppConfiguration.UI.cardCornerRadius,
                    style: .continuous
                )
                .fill(Color(UIColor.secondarySystemBackground))
            )
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Team: \(team.name ?? "Unnamed Team"), Level \(team.level)\(team.division.map { ", \($0)" } ?? "")")
        .accessibilityHint("Double tap to select this team for focused analysis")
    }
}

#if DEBUG
    #Preview {
        @MainActor
        func makePreview() -> some View {
            let controller = PersistenceController(inMemory: true)
            let context = controller.container.viewContext

            // Create some sample teams for the preview
            let team1 = Team(context: context)
            team1.id = UUID()
            team1.name = "Chaos"
            team1.level = 1
            team1.createdDate = Date()

            let team2 = Team(context: context)
            team2.id = UUID()
            team2.name = "Rogue"
            team2.level = 2
            team2.createdDate = Date()

            let team3 = Team(context: context)
            team3.id = UUID()
            team3.name = "Senior Smack"
            team3.level = 3
            team3.createdDate = Date()

            _ = try? context.save()

            return TeamSelectionView { _ in
                AppLogger.ui("Team selected in preview", level: .debug)
            }
            .environment(\.managedObjectContext, context)
        }
        return makePreview()
    }
#endif
