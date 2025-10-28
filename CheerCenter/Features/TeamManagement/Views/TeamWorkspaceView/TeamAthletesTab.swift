import CoreData
import Foundation
import SwiftUI

struct TeamAthletesTab: View {
    let team: Team
    let onSwitchTeam: () -> Void
    @ObservedObject var athleteViewModel: AthleteViewModel
    
    @FetchRequest private var athletes: FetchedResults<Athlete>
    
    init(team: Team, onSwitchTeam: @escaping () -> Void, athleteViewModel: AthleteViewModel) {
        self.team = team
        self.onSwitchTeam = onSwitchTeam
        self.athleteViewModel = athleteViewModel
        // Optimize fetch request to avoid loading unnecessary relationships
        self._athletes = CoreDataRequestBuilder.createAthleteFetchRequest(for: team)
    }

    var body: some View {
        List {
            if athletes.isEmpty {
                EmptyStateView(
                    systemImage: "person.3",
                    title: "No athletes yet",
                    message: "Add athletes to build your roster",
                    actionTitle: "Add Athlete"
                ) {
                    startAddAthleteFlow()
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            } else {
                ForEach(athletes, id: \.objectID) { athlete in
                    EnhancedAthleteRowView(
                        athlete: athlete,
                        athleteViewModel: athleteViewModel
                    )
                }
                .onDelete(perform: deleteAthletes)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Athletes (\(athletes.count))")
        .navigationBarTitleDisplayMode(.inline)
        .onReceive(NotificationCenter.default.publisher(for: .athleteDataChanged)) { _ in
            // FetchRequest automatically reflects changes; no manual refresh needed
        }
    }

    private func startAddAthleteFlow() {
        athleteViewModel.prepareForAddAthlete()
        athleteViewModel.showingAddAthlete = true
    }

    private func deleteAthletes(offsets: IndexSet) {
        Task {
            for index in offsets {
                await athleteViewModel.deleteAthlete(athletes[index])
            }
        }
    }
}

// MARK: - Preview

#Preview {
    let context = PersistenceController.preview.container.viewContext
    let team = Team(context: context)
    team.id = UUID()
    team.name = "Sample Team"
    team.level = 1
    team.createdDate = Date()
    
    let coreDataService = BaseCoreDataService(context: context)
    let athleteViewModel = AthleteViewModel(coreDataService: coreDataService)
    
    return TeamAthletesTab(team: team, onSwitchTeam: {}, athleteViewModel: athleteViewModel)
        .environment(\.managedObjectContext, context)
}
