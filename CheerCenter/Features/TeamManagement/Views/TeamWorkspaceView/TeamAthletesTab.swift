import CoreData
import Foundation
import SwiftUI

struct TeamAthletesTab: View {
    let team: Team
    let onSwitchTeam: () -> Void
    @ObservedObject var athleteViewModel: AthleteViewModel
    @EnvironmentObject var skillViewModel: SkillViewModel
    
    @FetchRequest private var athletes: FetchedResults<Athlete>
    @State private var showingEditSheet = false
    @State private var athleteToEdit: Athlete?
    @State private var searchText = ""
    
    // Multi-selection state
    @State private var selectedAthletes: Set<NSManagedObjectID> = []
    @State private var isMultiSelectMode = false
    @State private var showingInspector = false
    
    init(team: Team, onSwitchTeam: @escaping () -> Void, athleteViewModel: AthleteViewModel) {
        self.team = team
        self.onSwitchTeam = onSwitchTeam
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
    
    var body: some View {
        Group {
            if filteredAthletes.isEmpty {
                emptyState
            } else {
                AthleteListView(
                    athletes: filteredAthletes,
                    athleteViewModel: athleteViewModel,
                    isMultiSelectMode: isMultiSelectMode,
                    selectedAthletes: $selectedAthletes,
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
        .searchable(text: $searchText, prompt: "Search athletes...")
        .listStyle(.insetGrouped)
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
                    HStack(spacing: 4) {
                        Image(systemName: isMultiSelectMode ? "checkmark.circle.fill" : "circle")
                        Text(isMultiSelectMode ? "Done" : "Select")
                    }
                    .font(.caption)
                }
            }
        }
        .refreshable {
            await refreshAthletes()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name.athleteDataChanged, object: nil)) { _ in
            // FetchRequest automatically reflects changes; no manual refresh needed
        }
        .sheet(isPresented: $showingEditSheet) {
            if let athleteToEdit = self.athleteToEdit {
                // Re-use AddAthleteView for editing by calling the editAthlete static method
                AddAthleteView.editAthlete(team: team, athlete: athleteToEdit) {
                    showingEditSheet = false
                    self.athleteToEdit = nil
                }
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

    private var emptyState: some View {
        // Using a List to contain the EmptyStateView ensures consistent background and styling.
        List {
            if !searchText.isEmpty {
                EmptyStateView(
                    systemImage: "magnifyingglass",
                    title: "No matches found",
                    message: "No athletes match '\(searchText)'",
                    actionTitle: nil,
                    action: nil
                )
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            } else {
                EmptyStateView(
                    systemImage: "person.3",
                    title: "No athletes yet",
                    message: "Add athletes to build your roster",
                    actionTitle: "Add Athlete",
                    action: {
                        startAddAthleteFlow()
                    }
                )
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }
        }
    }

    // MARK: - Private Methods
    private func startAddAthleteFlow() {
        athleteViewModel.prepareForAddAthlete()
        athleteViewModel.showingAddAthlete = true
    }

    private func deleteAthletes(offsets: IndexSet) {
        offsets.map { athletes[$0] }.forEach { athlete in
            Task { await athleteViewModel.deleteAthlete(athlete) }
        }
    }
    
    private func handleEdit(athlete: Athlete) {
        athleteToEdit = athlete
        showingEditSheet = true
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
    let athletes: [Athlete]
    @ObservedObject var athleteViewModel: AthleteViewModel
    let isMultiSelectMode: Bool
    @Binding var selectedAthletes: Set<NSManagedObjectID>
    let onEdit: (Athlete) -> Void
    let onDelete: (IndexSet) -> Void
    let onSelectionChanged: (Set<NSManagedObjectID>) -> Void

    var body: some View {
        List {
            ForEach(athletes, id: \.objectID) { athlete in
                // Calculate the data here in the parent view
                let skillStats = athleteViewModel.skillAssignmentService.getSkillAssignmentStats(for: athlete)
                let skillAssignments = athleteViewModel.skillAssignmentService.getSkillAssignments(for: athlete)
                let groupedSkills = groupSkills(skillAssignments)
                let isSelected = selectedAthletes.contains(athlete.objectID)
                
                EnhancedAthleteRowView(
                    athlete: athlete,
                    skillStats: skillStats,
                    groupedSkills: groupedSkills,
                    onEdit: { selectedAthlete in
                        onEdit(selectedAthlete)
                    },
                    isMultiSelectMode: isMultiSelectMode,
                    isSelected: isSelected,
                    onToggleSelection: {
                        if selectedAthletes.contains(athlete.objectID) {
                            selectedAthletes.remove(athlete.objectID)
                        } else {
                            selectedAthletes.insert(athlete.objectID)
                        }
                        onSelectionChanged(selectedAthletes)
                    }
                )
                .environmentObject(athleteViewModel) // Pass the ViewModel for the sheet
            }
            .onDelete(perform: onDelete)
        }
    }
    
    private func groupSkills(_ assignments: [SkillAssignment]) -> [EnhancedAthleteSkillSection] {
        let grouped = Dictionary(grouping: assignments) { $0.sectionName }
        return grouped.map { sectionName, skills in
            EnhancedAthleteSkillSection(sectionName: sectionName, skills: skills.sorted { $0.sectionOrder < $1.sectionOrder })
        }.sorted { $0.sectionName < $1.sectionName }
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
        TeamAthletesTab(team: previewData.team, onSwitchTeam: {}, athleteViewModel: previewData.athleteViewModel)
            .environment(\.managedObjectContext, previewData.context)
    }
    
    @MainActor
    private static func createPreviewData() -> (team: Team, context: NSManagedObjectContext, athleteViewModel: AthleteViewModel) {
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
        
        let athleteViewModel = AthleteViewModel(coreDataService: BaseCoreDataService(context: context))
        
        return (team: team, context: context, athleteViewModel: athleteViewModel)
    }
}
