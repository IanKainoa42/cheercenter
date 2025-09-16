import SwiftUI
import CoreData
import Foundation
import UIKit

struct TeamFocusedView: View {
    let team: Team
    @StateObject private var athleteViewModel = AthleteViewModel()
    @StateObject private var stuntGroupViewModel = StuntGroupViewModel()
    
    @FetchRequest private var athletes: FetchedResults<Athlete>
    
    init(team: Team) {
        self.team = team
        // Only fetch athletes for this specific team - no other data loaded
        self._athletes = FetchRequest<Athlete>(
            sortDescriptors: [NSSortDescriptor(key: "name", ascending: true)],
            predicate: NSPredicate(format: "team == %@", team)
        )
        // Set the team immediately in the view models
        self._athleteViewModel = StateObject(wrappedValue: {
            let vm = AthleteViewModel()
            vm.setTeam(team)
            return vm
        }())
        self._stuntGroupViewModel = StateObject(wrappedValue: {
            let vm = StuntGroupViewModel()
            vm.setTeam(team)
            return vm
        }())
    }
    
    var body: some View {
        TabView {
            // Athletes Tab
            NavigationStack {
                List {
                    SwiftUI.Section {
                        TeamOverviewHeader(team: team, athleteCount: athletes.count)
                            .listRowInsets(EdgeInsets(top: 20, leading: 16, bottom: 12, trailing: 16))
                            .listRowBackground(Color.clear)
                    }
                    .listSectionSeparator(.hidden)

                    if athletes.isEmpty {
                        SwiftUI.Section {
                            EmptyStateView(
                                systemImage: "person.3",
                                title: "No athletes yet",
                                message: "Add athletes to build your roster and get started with your team",
                                actionTitle: "Add Athlete"
                            ) {
                                athleteViewModel.prepareForAddAthlete()
                                athleteViewModel.showingAddAthlete = true
                            }
                        }
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                        .listSectionSeparator(.hidden)
                    } else {
                        SwiftUI.Section {
                            ForEach(athletes, id: \.objectID) { athlete in
                                AthleteRowView(name: athlete.name ?? "Unnamed Athlete")
                            }
                            .onDelete(perform: deleteAthletes)
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .navigationTitle("Athletes")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("Add Athlete") {
                            athleteViewModel.prepareForAddAthlete()
                            athleteViewModel.showingAddAthlete = true
                        }
                    }
                }
                .sheet(isPresented: $athleteViewModel.showingAddAthlete) {
                    AddAthleteView(team: team)
                        .environmentObject(athleteViewModel)
                }
            }
            .tabItem {
                Image(systemName: "person.3")
                Text("Athletes")
            }

            // Stunt Groups Tab
            NavigationStack {
                StuntGroupManagementView(team: team)
                    .environmentObject(stuntGroupViewModel)
            }
                .tabItem {
                    Image(systemName: "person.3.fill")
                    Text("Stunt Groups")
                }

            // Routine Tab
            NavigationStack {
                RoutineListView(team: team)
            }
                .tabItem {
                    Image(systemName: "list.bullet.rectangle")
                    Text("Routine")
                }
        }
    }
    
    private func deleteAthletes(offsets: IndexSet) {
        for index in offsets {
            athleteViewModel.deleteAthlete(athletes[index])
        }
    }
}

private struct TeamOverviewHeader: View {
    let team: Team
    let athleteCount: Int

    private var athleteLabel: String {
        "\(athleteCount) athlete\(athleteCount == 1 ? "" : "s")"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                Text(team.name ?? "Unnamed Team")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .multilineTextAlignment(.leading)

                Spacer(minLength: 16)

                LevelBadge(
                    level: Int(team.level),
                    font: .callout.weight(.semibold),
                    horizontalPadding: 12,
                    verticalPadding: 6
                )
            }

            Text(athleteLabel)
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(.secondarySystemBackground))
        )
    }

}

private struct AthleteRowView: View {
    let name: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "person.circle.fill")
                .font(.title2)
                .foregroundColor(.blue)
                .accessibilityHidden(true)

            Text(name)
                .font(.body)

            Spacer()
        }
        .padding(.vertical, 4)
    }
}


#Preview {
    let context = PersistenceController.shared.container.viewContext
    let team = Team(context: context)
    team.id = UUID()
    team.name = "Sample Team"
    team.createdDate = Date()
    return TeamFocusedView(team: team)
}
