import SwiftUI
import CoreData
import Foundation

struct TeamAthletesTab: View {
    let team: Team
    let onSwitchTeam: () -> Void
    @EnvironmentObject var appState: AppStateManager
    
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
                        appState.athleteViewModel.prepareForAddAthlete()
                        appState.athleteViewModel.showingAddAthlete = true
                    }
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                } else {
                    ForEach(athletes, id: \.objectID) { athlete in
                        EnhancedAthleteRowView(
                            athlete: athlete,
                            athleteViewModel: appState.athleteViewModel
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
                        appState.athleteViewModel.prepareForAddAthlete()
                        appState.athleteViewModel.showingAddAthlete = true
                    }
                }
            }
            .sheet(isPresented: Binding(
                get: { appState.athleteViewModel.showingAddAthlete },
                set: { appState.athleteViewModel.showingAddAthlete = $0 }
            )) {
                AddAthleteView(team: team)
                    .environmentObject(appState.athleteViewModel)
            }
            .onReceive(NotificationCenter.default.publisher(for: .athleteDataChanged)) { _ in
                // No action needed - FetchRequest will automatically update
            }
        }
    }

    private func deleteAthletes(offsets: IndexSet) {
        Task {
            for index in offsets {
                await appState.athleteViewModel.deleteAthlete(athletes[index])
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
        .environmentObject(AppStateManager.shared)
}
