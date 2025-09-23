import SwiftUI
import CoreData
import Foundation

struct SkillAssignmentView: View {
    let skill: Skill
    @EnvironmentObject var skillViewModel: SkillViewModel
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    
    @State private var selectedAthletes: Set<NSManagedObjectID> = []
    @State private var isMultiSelectMode = false
    
    // Performance optimization: debounce UI updates
    @StateObject private var uiDebouncer = GestureDebouncer(delay: 0.1)
    @StateObject private var gestureManager = LightweightGestureManager()
    @StateObject private var emergencyBlocker = EmergencyGestureBlocker()
    
    @FetchRequest private var athletes: FetchedResults<Athlete>
    
    private var filteredAthletes: [Athlete] {
        let athleteArray = Array(athletes)
        
        // For individual skills (tumbling, jumps), only show assigned athletes
        // since they're the only ones who can receive athlete falls
        if !skillViewModel.isStuntSkill(skill.name ?? "") && !skillViewModel.isTossSkill(skill.name ?? "") {
            return athleteArray.filter { skillViewModel.isAthleteAssigned($0, to: skill) }
        }
        
        // For stunt/toss skills, show all athletes (stunt group assignment is handled separately)
        return athleteArray
    }
    
    init(skill: Skill) {
        self.skill = skill
        // SkillAssignmentView initialized
        // Get all athletes from the same team as this skill's routine
        if let team = skill.routine?.team {
            self._athletes = FetchRequest<Athlete>(
                sortDescriptors: [NSSortDescriptor(keyPath: \Athlete.name, ascending: true)],
                predicate: NSPredicate(format: "team == %@", team)
            )
        } else {
            // Fallback if no team found - get all athletes
            self._athletes = FetchRequest<Athlete>(
                sortDescriptors: [NSSortDescriptor(keyPath: \Athlete.name, ascending: true)]
            )
        }
    }
    
    var body: some View {
        // Route to appropriate assignment view based on skill type
        if skillViewModel.isStuntSkill(skill.name ?? "") || skillViewModel.isTossSkill(skill.name ?? "") {
            // Check if this is a multi-attempt skill
            if skill.attemptCount > 1 {
                multiAttemptStuntGroupView
            } else {
                stuntGroupAssignmentView
            }
        } else {
            athleteAssignmentView
        }
    }
    
    private var multiAttemptStuntGroupView: some View {
        MultiAttemptStuntGroupView(skill: skill)
            .environmentObject(skillViewModel)
            .environmentObject(stuntGroupViewModel)
    }
    
    private var stuntGroupAssignmentView: some View {
        StuntGroupAssignmentView(skill: skill)
            .environmentObject(skillViewModel)
            .environmentObject(stuntGroupViewModel)
    }
    
    private var athleteAssignmentView: some View {
        NavigationView {
            VStack {
                // Skill Info Header
                VStack(spacing: 8) {
                    HStack {
                        Text(skill.name ?? "Unnamed Skill")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        if skill.isSequence {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .foregroundColor(.blue)
                        }
                    }
                    
                    Text(skill.difficulty ?? "Unknown")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(Color.gray.opacity(0.2))
                        .cornerRadius(8)
                    
                    if skill.isSequence, let _ = skill.sequenceSkills {
                        VStack(spacing: 4) {
                            Text("Sequence Skills:")
                                .font(.caption)
                                .fontWeight(.semibold)
                            
                            let skillCounts = skillViewModel.getSequenceSkillCounts(for: skill)
                            ForEach(Array(skillCounts.keys.sorted()), id: \.self) { skillName in
                                HStack {
                                    Text(skillName)
                                        .font(.caption)
                                    Spacer()
                                    Text("\(skillCounts[skillName] ?? 0)")
                                        .font(.caption)
                                        .fontWeight(.bold)
                                        .foregroundColor(.blue)
                                }
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(8)
                    }
                    
                    let athleteCount = getTotalAthletesForSkill(skill)
                    Text("\(athleteCount) athlete\(athleteCount == 1 ? "" : "s") assigned (\(athleteCount) attempt\(athleteCount == 1 ? "" : "s"))")
                        .font(.caption)
                        .foregroundColor(.blue)
                }
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(12)
                .padding(.horizontal)
                
                // Instruction text
                VStack(alignment: .leading, spacing: 4) {
                    Text("💡 Important:")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.orange)
                    
                    if !skillViewModel.isStuntSkill(skill.name ?? "") && !skillViewModel.isTossSkill(skill.name ?? "") {
                        Text("Only assigned athletes can receive athlete falls during run-throughs. Assign athletes to this skill to enable deduction tracking.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    } else {
                        Text("For stunt/toss skills, athletes are assigned via stunt groups. Only the assigned stunt group can receive building falls.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(Color.orange.opacity(0.1))
                .cornerRadius(8)
                .padding(.horizontal)
                
                // Context-aware filtering explanation
                VStack(spacing: 8) {
                    if !skillViewModel.isStuntSkill(skill.name ?? "") && !skillViewModel.isTossSkill(skill.name ?? "") {
                        Text("Showing only athletes assigned to this skill")
                            .font(.caption2)
                            .foregroundColor(.blue)
                            .padding(.horizontal)
                    } else {
                        Text("For stunt/toss skills, athletes are assigned via stunt groups")
                            .font(.caption2)
                            .foregroundColor(.orange)
                            .padding(.horizontal)
                    }
                }
                
                // Athletes List
                if filteredAthletes.isEmpty {
                    VStack(spacing: 24) {
                        Image(systemName: "person.3")
                            .font(.system(size: 64))
                            .foregroundColor(.secondary.opacity(0.7))

                        VStack(spacing: 8) {
                            Text("No athletes assigned to this skill")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(.primary)

                            Text("Assign athletes to this skill first, then they can receive athlete falls during run-throughs")
                                .font(.body)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 32)
                        }
                    }
                    .padding(.vertical, 48)
                    .padding(.horizontal)
                } else {
                    // Multi-selection controls
                    VStack(spacing: 12) {
                        HStack {
                            Button(isMultiSelectMode ? "Cancel" : "Select Multiple") {
                                isMultiSelectMode.toggle()
                                if !isMultiSelectMode {
                                    selectedAthletes.removeAll()
                                }
                            }
                            .buttonStyle(.bordered)
                            .foregroundColor(.blue)
                            
                            Spacer()
                            
                            if isMultiSelectMode {
                                HStack(spacing: 12) {
                                    Button("Select All") {
                                        selectedAthletes = Set(athletes.map { $0.objectID })
                                    }
                                    .buttonStyle(.bordered)
                                    .foregroundColor(.green)
                                    
                                    Button("Deselect All") {
                                        selectedAthletes.removeAll()
                                    }
                                    .buttonStyle(.bordered)
                                    .foregroundColor(.orange)
                                    
                                    Button("Assign Selected") {
                                        assignSelectedAthletes()
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .disabled(selectedAthletes.isEmpty)
                                }
                            }
                        }
                        .padding(.horizontal)
                        
                        if isMultiSelectMode && !selectedAthletes.isEmpty {
                            Text("\(selectedAthletes.count) athlete\(selectedAthletes.count == 1 ? "" : "s") selected")
                                .font(.caption)
                                .foregroundColor(.blue)
                                .padding(.horizontal)
                        }
                    }
                    
                    List {
                        ForEach(filteredAthletes, id: \.id) { athlete in
                            HStack {
                                // Selection indicator
                                if isMultiSelectMode {
                                    Image(systemName: selectedAthletes.contains(athlete.objectID) ? "checkmark.circle.fill" : "circle")
                                        .font(.title2)
                                        .foregroundColor(selectedAthletes.contains(athlete.objectID) ? .blue : .gray)
                                } else {
                                    Image(systemName: skillViewModel.isAthleteAssigned(athlete, to: skill) ? "checkmark.circle.fill" : "circle")
                                        .font(.title2)
                                        .foregroundColor(skillViewModel.isAthleteAssigned(athlete, to: skill) ? .green : .gray)
                                }
                                
                                Text(athlete.name ?? "Unnamed Athlete")
                                    .font(.body)
                                
                                Spacer()
                                
                                if !isMultiSelectMode && skillViewModel.isAthleteAssigned(athlete, to: skill) {
                                    Text("Assigned")
                                        .font(.caption)
                                        .foregroundColor(.green)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Color.green.opacity(0.1))
                                        .cornerRadius(4)
                                }
                            }
                            .contentShape(Rectangle())
                            .onTapGesture {
                                if isMultiSelectMode {
                                    toggleAthleteSelection(athlete)
                                } else {
                                    // Execute Core Data operations immediately
                                    if skillViewModel.isAthleteAssigned(athlete, to: skill) {
                                        skillViewModel.unassignAthleteSync(athlete, from: skill, context: viewContext)
                                    } else {
                                        skillViewModel.assignAthleteSync(athlete, to: skill, context: viewContext)
                                    }
                                }
                            }
                        }
                    }
                    .listStyle(PlainListStyle())
                }
            }
            .navigationTitle("Assign Athletes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private func getTotalAthletesForSkill(_ skill: Skill) -> Int {
        return skill.athletes?.count ?? 0
    }
    
    private func toggleAthleteSelection(_ athlete: Athlete) {
        // Debounce UI updates to prevent excessive re-renders
        uiDebouncer.debounce {
            if selectedAthletes.contains(athlete.objectID) {
                selectedAthletes.remove(athlete.objectID)
            } else {
                selectedAthletes.insert(athlete.objectID)
            }
        }
    }
    
    private func assignSelectedAthletes() {
        let athletesToAssign = athletes.filter { selectedAthletes.contains($0.objectID) }
        skillViewModel.bulkAssignAthletes(athletesToAssign, to: [skill], context: viewContext)
        selectedAthletes.removeAll()
        isMultiSelectMode = false
    }

// MARK: - Supporting Types

#Preview {
    SkillAssignmentView(skill: {
        let context = PersistenceController.shared.container.viewContext
        let skill = Skill(context: context)
        skill.id = UUID()
        skill.name = "Back Handspring"
        skill.difficulty = "Intermediate"
        return skill
    }())
    .environmentObject(SkillViewModel())
    .environmentObject(StuntGroupViewModel())
}
}
