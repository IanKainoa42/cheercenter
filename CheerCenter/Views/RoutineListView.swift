import SwiftUI
import CoreData
import Foundation
#if canImport(UIKit)
import UIKit
#endif

struct RoutineListView: View {
    let team: Team
    @StateObject private var routineViewModel = RoutineViewModel()
    @State private var showingEditRoutine = false
    @State private var showingScoring = false
    
    @Environment(\.managedObjectContext) private var viewContext
    
    // Use @FetchRequest to get skills directly from routine
    @FetchRequest private var skills: FetchedResults<Skill>
    
    // Computed property to get the team's routine
    private var teamRoutine: Routine? {
        return team.routine
    }
    
    init(team: Team) {
        self.team = team
        if let routine = team.routine {
            self._skills = FetchRequest<Skill>(
                sortDescriptors: [
                    NSSortDescriptor(keyPath: \Skill.sectionOrder, ascending: true),
                    NSSortDescriptor(keyPath: \Skill.name, ascending: true)
                ],
                predicate: NSPredicate(format: "routine == %@", routine)
            )
        } else {
            self._skills = FetchRequest<Skill>(
                sortDescriptors: [
                    NSSortDescriptor(keyPath: \Skill.sectionOrder, ascending: true),
                    NSSortDescriptor(keyPath: \Skill.name, ascending: true)
                ],
                predicate: NSPredicate(value: false)
            )
        }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                if let routine = teamRoutine {
                    routineView(routine: routine)
                } else {
                    noRoutineView
                }
            }
            .navigationTitle(team.name ?? "Team")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button("Edit Routine") {
                            showingEditRoutine = true
                        }
                        
                        Button("View Scoring") {
                            showingScoring = true
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
        .sheet(isPresented: $showingEditRoutine) {
            if let routine = teamRoutine {
                EditRoutineSheetView(routine: routine)
            }
        }
        .sheet(isPresented: $showingScoring) {
            RoutineScoringView(team: team)
        }
    }
    
    private func routineView(routine: Routine) -> some View {
        ScrollView {
            VStack(spacing: 20) {
                // Routine header
                VStack(spacing: 12) {
                    Text("Routine")
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Text("\(skills.count) skills")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(12)
                .padding(.horizontal)
                
                // Main routine view
                VStack(spacing: 16) {
                    NavigationLink(destination: FlexibleRoutineView(routine: routine)) {
                        VStack(spacing: 12) {
                            Image(systemName: "list.bullet.rectangle")
                                .font(.system(size: 48))
                                .foregroundColor(.blue)
                            
                            Text("View Routine")
                                .font(.headline)
                                .foregroundColor(.primary)
                            
                            Text("Tap to view and edit routine details")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                        .background(Color(.systemGray6))
                        .cornerRadius(12)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
                .padding(.horizontal)
            }
        }
    }
    
    private var noRoutineView: some View {
        VStack(spacing: 24) {
            Image(systemName: "list.bullet.rectangle")
                .font(.system(size: 64))
                .foregroundColor(.secondary.opacity(0.7))

            VStack(spacing: 8) {
                Text("No Routine Yet")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)

                Text("Create a routine to start building your team's performance")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }

            Button(action: {
                routineViewModel.addRoutine(to: team)
            }) {
                Label("Create Routine", systemImage: "plus")
                    .font(.headline)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding(.vertical, 48)
        .padding(.horizontal)
    }
}

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let team = Team(context: context)
    team.id = UUID()
    team.name = "Preview Team"
    
    return RoutineListView(team: team)
}
