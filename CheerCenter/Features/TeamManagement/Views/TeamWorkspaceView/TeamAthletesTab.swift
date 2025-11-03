import CoreData
import Foundation
import SwiftUI

struct TeamAthletesTab: View {
    let team: Team
    let onSwitchTeam: () -> Void
    @ObservedObject var athleteViewModel: AthleteViewModel
    
    @FetchRequest private var athletes: FetchedResults<Athlete>
    @State private var showingEditSheet = false
    @State private var athleteToEdit: Athlete?
    
    init(team: Team, onSwitchTeam: @escaping () -> Void, athleteViewModel: AthleteViewModel) {
        self.team = team
        self.onSwitchTeam = onSwitchTeam
        self.athleteViewModel = athleteViewModel
        // Optimize fetch request to avoid loading unnecessary relationships
        self._athletes = CoreDataRequestBuilder.createAthleteFetchRequest(for: team)
    }

    @Environment(\.managedObjectContext) private var viewContext
    
    var body: some View {
        Group {
            if athletes.isEmpty {
                emptyState
            } else {
                AthleteListView(
                    athletes: athletes,
                    athleteViewModel: athleteViewModel,
                    onEdit: handleEdit,
                    onDelete: deleteAthletes
                )
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Athletes (\(athletes.count))")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable {
            await refreshAthletes()
        }
        .onReceive(NotificationCenter.default.publisher(for: .athleteDataChanged, object: nil
)) { _ in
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
    }

    // MARK: - Subviews

    private var emptyState: some View {
        // Using a List to contain the EmptyStateView ensures consistent background and styling.
        List {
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
    let athletes: FetchedResults<Athlete>
    @ObservedObject var athleteViewModel: AthleteViewModel
    let onEdit: (Athlete) -> Void
    let onDelete: (IndexSet) -> Void

    var body: some View {
        List {
            ForEach(athletes, id: \.objectID) { athlete in
                // Calculate the data here in the parent view
                let skillStats = athleteViewModel.skillAssignmentService.getSkillAssignmentStats(for: athlete)
                let skillAssignments = athleteViewModel.skillAssignmentService.getSkillAssignments(for: athlete)
                let groupedSkills = groupSkills(skillAssignments)
                
                EnhancedAthleteRowView(
                    athlete: athlete,
                    skillStats: skillStats,
                    groupedSkills: groupedSkills,
                    onEdit: { selectedAthlete in
                        onEdit(selectedAthlete)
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

private struct TeamAthletesTabPreview: View {
    private let context = PersistenceController.preview.container.viewContext
    private let team: Team
    private let athleteViewModel: AthleteViewModel
    
    init() {
        self.context = PersistenceController.preview.container.viewContext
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
        
        self.team = team
        self.athleteViewModel = AthleteViewModel(coreDataService: BaseCoreDataService(context: context))
    }
    
    var body: some View {
        TeamAthletesTab(team: team, onSwitchTeam: {}, athleteViewModel: athleteViewModel)
            .environment(\.managedObjectContext, context)
    }
}
