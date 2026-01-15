import CoreData
import Foundation
import SwiftUI

/// A data structure to hold pre-calculated data for each athlete row, improving list performance.
private struct AthleteRowData {
    let athlete: Athlete
    let skillStats: AthleteSkillStats
    let groupedSkills: [EnhancedAthleteSkillSection]
}

private struct AthleteEditorConfig: Identifiable {
    var id: UUID { athlete.id ?? UUID() }
    let athlete: Athlete
}

struct TeamAthletesTab: View {
    let team: Team
    @ObservedObject var athleteViewModel: AthleteViewModel
    @EnvironmentObject var skillViewModel: SkillViewModel

    @FetchRequest private var athletes: FetchedResults<Athlete>
    @State private var athleteEditorConfig: AthleteEditorConfig?
    @State private var searchText = ""

    // Multi-selection state
    @State private var selectedAthletes: Set<UUID> = []
    @State private var isMultiSelectMode = false
    @State private var showingInspector = false

    init(team: Team, athleteViewModel: AthleteViewModel) {
        self.team = team
        self.athleteViewModel = athleteViewModel
        // Optimize fetch request to avoid loading unnecessary relationships
        self._athletes = CoreDataRequestBuilder.createAthleteFetchRequest(for: team)
    }

    @EnvironmentObject var workspaceViewModel: TeamWorkspaceViewModel
    @Environment(\.managedObjectContext) private var viewContext

    private var filteredAthletes: [Athlete] {
        guard !searchText.isEmpty else {
            return Array(athletes)
        }
        return athletes.filter { athlete in
            (athlete.name ?? "").localizedCaseInsensitiveContains(searchText)
        }
    }

    /// Prepares the data for each athlete row once, avoiding expensive calculations inside the ForEach loop.
    private var athleteRowData: [AthleteRowData] {
        filteredAthletes.map { athlete in
            let skillStats = athleteViewModel.skillAssignmentService.getSkillAssignmentStats(
                for: athlete)
            let skillAssignments = athleteViewModel.skillAssignmentService.getSkillAssignments(
                for: athlete)
            let groupedSkills = groupSkills(skillAssignments)
            return AthleteRowData(
                athlete: athlete, skillStats: skillStats, groupedSkills: groupedSkills)
        }
    }

    var body: some View {
        mainContent
            .background(Color(uiColor: .systemGroupedBackground))
            .searchable(text: $searchText, prompt: "Search athletes...")
            .navigationTitle("Athletes (\(athletes.count))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        isMultiSelectMode.toggle()
                        if !isMultiSelectMode {
                            selectedAthletes.removeAll()
                            showingInspector = false
                        }
                    }) {
                        Label(
                            isMultiSelectMode ? "Done" : "Select",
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
            .sheet(item: $athleteEditorConfig) { config in
                AddAthleteView.editAthlete(team: team, athlete: config.athlete) {
                    athleteEditorConfig = nil
                }
            }
            .sheet(isPresented: $showingInspector) {
                if !selectedAthletes.isEmpty {
                    MultipleAthletesInspectorView(
                        selectedAthleteIDs: selectedAthletes,
                        team: team
                    )
                    .environmentObject(athleteViewModel)
                    .environmentObject(skillViewModel)
                }
            }
    }

    // MARK: - Subviews

    private var mainContent: some View {
        Group {
            if filteredAthletes.isEmpty {
                TeamAthletesEmptyStateView(
                    searchText: searchText, onAddAthlete: startAddAthleteFlow)
            } else {
                AthleteListView(
                    // Pass the pre-calculated data to the list view.
                    athletesData: athleteRowData,
                    isMultiSelectMode: isMultiSelectMode,
                    selectedAthletes: $selectedAthletes,
                    athleteViewModel: athleteViewModel,
                    onEdit: handleEdit,
                    onDelete: deleteAthletes,
                    onSelectionChanged: { selectedAthletes in
                        if !selectedAthletes.isEmpty {
                            showingInspector = true
                        } else {
                            showingInspector = false
                        }
                    }
                )
            }
        }
    }

    // MARK: - Private Methods
    private func startAddAthleteFlow() {
        workspaceViewModel.activeSheet = .addAthlete
    }

    private func deleteAthletes(offsets: IndexSet) {
        offsets.map { filteredAthletes[$0] }.forEach { athlete in
            Task { await athleteViewModel.deleteAthlete(athlete) }
        }
    }

    private func handleEdit(athlete: Athlete) {
        athleteEditorConfig = AthleteEditorConfig(athlete: athlete)
    }

    @MainActor
    private func refreshAthletes() async {
        // Refresh Core Data context to pick up any external changes
        viewContext.refreshAllObjects()
        // Also refresh the view model's data
        athleteViewModel.setTeam(team)
    }

    /// Helper to group skill assignments by section name. Moved from AthleteListView.
    private func groupSkills(_ assignments: [SkillAssignment]) -> [EnhancedAthleteSkillSection] {
        let grouped = Dictionary(grouping: assignments) { $0.sectionName }
        return grouped.map { sectionName, skills in
            EnhancedAthleteSkillSection(
                sectionName: sectionName,
                skills: skills.sorted { $0.sectionOrder < $1.sectionOrder })
        }.sorted { $0.sectionName < $1.sectionName }
    }
}

// MARK: - Extracted Subviews

private struct AthleteListView: View {
    let athletesData: [AthleteRowData]
    let isMultiSelectMode: Bool
    @Binding var selectedAthletes: Set<UUID>
    @ObservedObject var athleteViewModel: AthleteViewModel
    let onEdit: (Athlete) -> Void
    let onDelete: (IndexSet) -> Void
    let onSelectionChanged: (Set<UUID>) -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Summary Header
                AthleteSummaryView(athleteCount: athletesData.count)
                    .padding(.horizontal)
                    .padding(.top)

                LazyVStack(spacing: 8) {
                    ForEach(Array(athletesData.enumerated()), id: \.element.athlete.id) {
                        index, data in
                        let isSelected = selectedAthletes.contains(data.athlete.id ?? UUID())

                        // Create the row view model on the fly.
                        // Note: In a production app, this might be better handled by a parent ViewModel
                        // or a more persistent store to avoid recreation, but for this integration it's acceptable.
                        let rowViewModel = AthleteAnalyticsRowViewModel(
                            athlete: data.athlete,
                            athleteViewModel: athleteViewModel
                        )

                        EnhancedAthleteRowView(
                            index: index + 1,
                            athlete: data.athlete,
                            skillStats: data.skillStats,
                            groupedSkills: data.groupedSkills,
                            onEdit: { selectedAthlete in
                                onEdit(selectedAthlete)
                            },
                            isMultiSelectMode: isMultiSelectMode,
                            isSelected: isSelected,
                            onToggleSelection: {
                                if selectedAthletes.contains(data.athlete.id ?? UUID()) {
                                    selectedAthletes.remove(data.athlete.id ?? UUID())
                                } else {
                                    selectedAthletes.insert(data.athlete.id ?? UUID())
                                }
                                onSelectionChanged(selectedAthletes)
                            }
                        )
                        .padding(.horizontal)
                        .environmentObject(athleteViewModel)
                    }
                    .onDelete(perform: onDelete)
                }
            }
            .padding(.bottom)
        }
        .scrollContentBackground(.hidden)
        .background(Color(uiColor: .systemGroupedBackground))  // Use consistent background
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
