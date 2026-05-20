import CoreData
import Foundation
import SwiftUI

/// A data structure to hold pre-calculated data for each athlete row, improving list performance.
private struct AthleteRowData {
    let athlete: Athlete
    let skillStats: AthleteSkillStats
    let groupedSkills: [EnhancedAthleteSkillSection]
}

struct TeamAthletesTab: View {
    let team: Team
    @ObservedObject var athleteViewModel: AthleteViewModel
    @EnvironmentObject var workspaceViewModel: TeamWorkspaceViewModel
    @EnvironmentObject var skillViewModel: SkillViewModel

    @FetchRequest private var athletes: FetchedResults<Athlete>
    @State private var searchText = ""

    // Multi-selection state
    @State private var selectedAthletes: Set<UUID> = []
    @State private var isMultiSelectMode = false
    @State private var isCreatingPlaceholders = false
    @State private var athletePendingDeletion: Athlete?
    @State private var showingDeleteConfirmation = false

    init(team: Team, athleteViewModel: AthleteViewModel) {
        self.team = team
        self.athleteViewModel = athleteViewModel
        // Optimize fetch request to avoid loading unnecessary relationships
        self._athletes = CoreDataRequestBuilder.createAthleteFetchRequest(for: team)
    }
    @Environment(\.managedObjectContext) private var viewContext

    private var filteredAthletes: [Athlete] {
        guard !searchText.isEmpty else {
            return Array(athletes)
        }
        return athletes.filter { athlete in
            (athlete.name ?? "").localizedCaseInsensitiveContains(searchText)
        }
    }

    private var teamSize: Int {
        team.effectiveAthleteCount
    }

    /// Prepares the data for each athlete row once, avoiding expensive calculations inside the ForEach loop.
    private var athleteRowData: [AthleteRowData] {
        filteredAthletes.map { athlete in
            let skillStats = athleteViewModel.skillAssignmentService.getSkillAssignmentStats(
                for: athlete)
            let groupedSkills = athleteViewModel.skillAssignmentService.getGroupedSkillAssignments(
                for: athlete.id ?? UUID())
            return AthleteRowData(
                athlete: athlete, skillStats: skillStats, groupedSkills: groupedSkills)
        }
    }

    var body: some View {
        mainContent
            .background(AppConfiguration.Colors.secondaryBackground)
            .toolbar {
                ToolbarItemGroup(placement: .primaryAction) {
                    if isMultiSelectMode && !selectedAthletes.isEmpty {
                        Button("Modify Skills (\(selectedAthletes.count))") {
                            workspaceViewModel.activeSheet = .multipleAthletesInspector(
                                selectedAthletes)
                        }
                        .font(.caption)
                        .bold()
                    }

                    Button(action: {
                        isMultiSelectMode.toggle()
                        if !isMultiSelectMode {
                            selectedAthletes.removeAll()
                        }
                    }) {
                        Label(
                            isMultiSelectMode ? "Cancel" : "Select",
                            systemImage: isMultiSelectMode ? "checkmark.circle.fill" : "circle"
                        )
                        .font(.caption)
                    }
                }
            }
            .refreshable {
                await refreshAthletes()
            }
            .onReceive(
                NotificationCenter.default.publisher(
                    for: NSNotification.Name.athleteDataChanged, object: nil)
            ) { _ in
                // FetchRequest automatically reflects changes; no manual refresh needed
            }
            .alert("Delete Athlete", isPresented: $showingDeleteConfirmation) {
                Button("Cancel", role: .cancel) {
                    athletePendingDeletion = nil
                }
                Button("Delete", role: .destructive) {
                    deleteConfirmedAthlete()
                }
            } message: {
                if let athlete = athletePendingDeletion {
                    Text(
                        "Are you sure you want to delete '\(athlete.name ?? "this athlete")'? This cannot be undone."
                    )
                }
            }
    }

    // MARK: - Subviews

    private var mainContent: some View {
        AthleteListView(
            // Pass the pre-calculated data to the list view.
            athletesData: athleteRowData,
            teamSize: teamSize,
            isMultiSelectMode: isMultiSelectMode,
            selectedAthletes: $selectedAthletes,
            athleteViewModel: athleteViewModel,
            searchText: searchText,
            totalAthleteCount: athletes.count,
            onAddAthlete: startAddAthleteFlow,
            onCreatePlaceholders: createPlaceholderAthletes,
            onEdit: handleEdit,
            onDelete: confirmDeleteAthlete
        ) { _ in
            // Selection is handled via toolbar actions, not auto-trigger
        }
        .searchable(text: $searchText, prompt: "Search athletes...")
    }

    // MARK: - Private Methods
    private func startAddAthleteFlow() {
        workspaceViewModel.activeSheet = .addAthlete
    }

    private func createPlaceholderAthletes() {
        let countToCreate = max(0, team.effectiveAthleteCount - athletes.count)
        guard countToCreate > 0, !isCreatingPlaceholders else { return }

        isCreatingPlaceholders = true

        Task {
            defer { isCreatingPlaceholders = false }
            do {
                _ = try await athleteViewModel.createPlaceholderAthletes(count: countToCreate, for: team)
                await refreshAthletes()
            } catch {
                AppLogger.error(
                    "Failed to create placeholder athletes: \(error.localizedDescription)",
                    category: .business
                )
            }
        }
    }

    private func confirmDeleteAthlete(offsets: IndexSet) {
        guard let firstIndex = offsets.first else { return }
        athletePendingDeletion = filteredAthletes[firstIndex]
        showingDeleteConfirmation = true
    }

    private func deleteConfirmedAthlete() {
        guard let athlete = athletePendingDeletion else { return }
        Task { await athleteViewModel.deleteAthlete(athlete) }
        athletePendingDeletion = nil
    }

    private func handleEdit(athlete: Athlete) {
        workspaceViewModel.activeSheet = .editAthlete(athlete)
    }

    @MainActor
    private func refreshAthletes() async {
        // Refresh Core Data context to pick up any external changes
        viewContext.refreshAllObjects()
        // Also refresh the view model's data
        athleteViewModel.setTeam(team)
    }
}

// MARK: - Extracted Subviews

private struct AthleteListView: View {
    let athletesData: [AthleteRowData]
    let teamSize: Int
    let isMultiSelectMode: Bool
    @Binding var selectedAthletes: Set<UUID>
    @ObservedObject var athleteViewModel: AthleteViewModel
    let searchText: String
    let totalAthleteCount: Int
    let onAddAthlete: () -> Void
    let onCreatePlaceholders: () -> Void
    let onEdit: (Athlete) -> Void
    let onDelete: (IndexSet) -> Void
    let onSelectionChanged: (Set<UUID>) -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if athletesData.isEmpty {
                    if !searchText.isEmpty {
                        EmptyStateView(
                            systemImage: "magnifyingglass",
                            title: "No matches found",
                            message: "No athletes match '\(searchText)'",
                            actionTitle: nil,
                            action: nil
                        )
                    } else {
                        VStack(spacing: 12) {
                            EmptyStateView(
                                systemImage: "person.3",
                                title: "No athletes yet",
                                message: teamSize > 0
                                    ? "Team size is set to \(teamSize). Add named athletes only when you want individual assignments and stats."
                                    : "Add athletes to build your roster",
                                actionTitle: "Add Athlete",
                                action: onAddAthlete
                            )

                            if teamSize > totalAthleteCount {
                                Button {
                                    onCreatePlaceholders()
                                } label: {
                                    Label("Create \(teamSize - totalAthleteCount) temporary athletes", systemImage: "person.crop.circle.badge.plus")
                                }
                                .buttonStyle(.borderedProminent)
                                .padding(.horizontal)
                                .accessibilityLabel("Create temporary athletes")
                            }
                        }
                    }
                } else {
                    // Summary Header
                    AthleteSummaryView(
                        rosteredAthleteCount: athletesData.count,
                        teamSize: teamSize
                    )
                        .padding(.horizontal)
                        .padding(.top)

                    LazyVStack(spacing: 8) {
                        ForEach(Array(athletesData.enumerated()), id: \.element.athlete.id) {
                            index, data in
                        let isSelected = selectedAthletes.contains(data.athlete.id ?? UUID())

                            EnhancedAthleteRowView(
                                index: index + 1,
                                athlete: data.athlete,
                                skillStats: data.skillStats,
                                groupedSkills: data.groupedSkills,
                                onEdit: { selectedAthlete in
                                    onEdit(selectedAthlete)
                                },
                                isMultiSelectMode: isMultiSelectMode,
                                isSelected: isSelected
                            ) {
                                if selectedAthletes.contains(data.athlete.id ?? UUID()) {
                                    selectedAthletes.remove(data.athlete.id ?? UUID())
                                } else {
                                    selectedAthletes.insert(data.athlete.id ?? UUID())
                                }
                                onSelectionChanged(selectedAthletes)
                            }
                            .padding(.horizontal)
                            .environmentObject(athleteViewModel)
                        }
                        .onDelete(perform: onDelete)
                    }
                }
            }
            .padding(.bottom)
        }
        .scrollContentBackground(.hidden)
        .background(AppConfiguration.Colors.secondaryBackground)  // Use consistent background
    }
}

// MARK: - Preview

#Preview {
    TeamAthletesTabPreview()
}

@MainActor
private struct TeamAthletesTabPreview: View {
    private let previewData = createPreviewData()

    var body: some View {
        TeamAthletesTab(team: previewData.team, athleteViewModel: previewData.athleteViewModel)
            .environment(\.managedObjectContext, previewData.context)
    }

    @MainActor
    private static func createPreviewData() -> (
        team: Team, context: NSManagedObjectContext, athleteViewModel: AthleteViewModel
    ) {
        let controller = PersistenceController(inMemory: true)
        let context = controller.container.viewContext

        let team = Team(context: context)
        team.id = UUID()
        team.name = "Preview Team"
        team.level = 1
        team.createdDate = Date()

        let athlete1 = Athlete(context: context)
        athlete1.id = UUID()
        athlete1.name = "John Doe"
        athlete1.team = team

        let athlete2 = Athlete(context: context)
        athlete2.id = UUID()
        athlete2.name = "Jane Smith"
        athlete2.team = team

        let athlete3 = Athlete(context: context)
        athlete3.id = UUID()
        athlete3.name = "Alex Johnson"
        athlete3.team = team

        _ = try? context.save()

        let athleteViewModel = AthleteViewModel(
            coreDataService: BaseCoreDataService(context: context))

        return (team: team, context: context, athleteViewModel: athleteViewModel)
    }
}
