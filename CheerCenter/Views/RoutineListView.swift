import SwiftUI
import CoreData
import Foundation
#if canImport(UIKit)
import UIKit
#endif

struct RoutineListView: View {
    let team: Team
    @StateObject private var routineViewModel = RoutineViewModel()
    @EnvironmentObject var skillViewModel: SkillViewModel
    @State private var showingEditRoutine = false
    @State private var showingScoring = false
    
    @Environment(\.managedObjectContext) private var viewContext
    
    // Use @FetchRequest to get skills directly from routine
    @FetchRequest private var skills: FetchedResults<Skill>
    
    // Computed property to get the team's routine
    private var teamRoutine: Routine? {
        return team.routine
    }
    
    // Cached computed properties to avoid repeated calculations
    private var totalSkillInstances: Int {
        skillViewModel.getTotalSkillInstances(for: Array(skills))
    }
    
    private var skillCount: Int {
        skills.count
    }
    
    // Check if skill cache is still loading
    private var isSkillCacheLoading: Bool {
        // This is a simple check - in a real app you might want to expose this from SkillViewModel
        return totalSkillInstances == 0 && !skills.isEmpty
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
                    
                    Text("\(totalSkillInstances) skills")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(12)
                .padding(.horizontal)
                
                // Main routine view - expanded to use more screen space
                VStack(spacing: 20) {
                    NavigationLink(destination: FlexibleRoutineView(routine: routine)) {
                        VStack(spacing: 16) {
                            Image(systemName: "list.bullet.rectangle")
                                .font(.system(size: 64))
                                .foregroundColor(.blue)
                            
                            Text("View Routine")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(.primary)
                            
                            Text("Tap to view and edit routine details")
                                .font(.body)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 20)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 40)
                        .background(Color(.systemGray6))
                        .cornerRadius(16)
                    }
                    .buttonStyle(PlainButtonStyle())
                    
                    // Additional routine information
                    VStack(spacing: 12) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Skill Types")
                                    .font(.headline)
                                    .foregroundColor(.primary)
                                Text("\(skillCount) different skills")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                            
                            Spacer()
                            
                            VStack(alignment: .trailing, spacing: 4) {
                                Text("Total Instances")
                                    .font(.headline)
                                    .foregroundColor(.primary)
                                Text("\(totalSkillInstances) athletes performing")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding()
                        .background(Color(.systemBackground))
                        .cornerRadius(12)
                        .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
                    }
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
