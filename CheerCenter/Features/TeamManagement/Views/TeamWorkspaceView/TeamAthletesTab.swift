import CoreData
import Foundation
import SwiftUI

struct TeamAthletesTab: View {
    let team: Team
    let onSwitchTeam: () -> Void
    @EnvironmentObject var athleteViewModel: AthleteViewModel
    
    @FetchRequest private var athletes: FetchedResults<Athlete>
    
    init(team: Team, onSwitchTeam: @escaping () -> Void) {
        self.team = team
        self.onSwitchTeam = onSwitchTeam
        // Optimize fetch request to avoid loading unnecessary relationships
        self._athletes = CoreDataRequestBuilder.createAthleteFetchRequest(for: team)
    }

    var body: some View {
        NavigationStack {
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
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    SwitchTeamButton(action: onSwitchTeam)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add Athlete") {
                        startAddAthleteFlow()
                    }
                }
            }
            .sheet(isPresented: Binding(
                get: { athleteViewModel.showingAddAthlete },
                set: { athleteViewModel.showingAddAthlete = $0 }
            )) {
                AddAthleteView.addAthlete(team: team) {
                    athleteViewModel.prepareForAddAthlete()
                    NotificationCenter.default.post(name: .athleteDataChanged, object: nil)
                }
                .environmentObject(athleteViewModel)
            }
            .onReceive(NotificationCenter.default.publisher(for: .athleteDataChanged)) { _ in
                // FetchRequest automatically reflects changes; no manual refresh needed
            }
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
    
    return TeamAthletesTab(team: team, onSwitchTeam: {})
        .environment(\.managedObjectContext, context)
        .environmentObject(AthleteViewModel())
}
