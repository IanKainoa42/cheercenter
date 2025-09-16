import SwiftUI
import CoreData

struct MultiSkillAssignmentView: View {
    let skills: [Skill]
    @EnvironmentObject var skillViewModel: SkillViewModel
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    
    @State private var selectedStuntGroups: Set<NSManagedObjectID> = []
    @State private var selectedAthletes: Set<NSManagedObjectID> = []
    @State private var isAssigning = false
    
    @FetchRequest private var stuntGroups: FetchedResults<StuntGroup>
    @FetchRequest private var athletes: FetchedResults<Athlete>
    
    init(skills: [Skill]) {
        self.skills = skills
        
        // Get the team from the first skill
        let team = skills.first?.section?.routine?.team
        
        // Fetch stunt groups for the team
        self._stuntGroups = FetchRequest<StuntGroup>(
            sortDescriptors: [NSSortDescriptor(keyPath: \StuntGroup.name, ascending: true)],
            predicate: team != nil ? NSPredicate(format: "team == %@", team!) : nil
        )
        
        // Fetch athletes for the team
        self._athletes = FetchRequest<Athlete>(
            sortDescriptors: [NSSortDescriptor(keyPath: \Athlete.name, ascending: true)],
            predicate: team != nil ? NSPredicate(format: "team == %@", team!) : nil
        )
    }
    
    private var stuntTossSkills: [Skill] {
        skills.filter { skill in
            skillViewModel.isStuntSkill(skill.name ?? "") || skillViewModel.isTossSkill(skill.name ?? "")
        }
    }
    
    private var individualSkills: [Skill] {
        skills.filter { skill in
            !skillViewModel.isStuntSkill(skill.name ?? "") && !skillViewModel.isTossSkill(skill.name ?? "")
        }
    }
    
    private var hasStuntTossSkills: Bool { !stuntTossSkills.isEmpty }
    private var hasIndividualSkills: Bool { !individualSkills.isEmpty }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                // Skills Summary
                VStack(alignment: .leading, spacing: 8) {
                    Text("Assigning \(skills.count) Skills")
                        .font(.headline)
                    
                    if hasStuntTossSkills && hasIndividualSkills {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("• \(stuntTossSkills.count) stunt/toss skills → assign to stunt groups")
                                .font(.caption)
                                .foregroundColor(.blue)
                            Text("• \(individualSkills.count) tumbling/jump skills → assign to athletes")
                                .font(.caption)
                                .foregroundColor(.green)
                        }
                    } else if hasStuntTossSkills {
                        Text("All skills are stunt/toss skills → assign to stunt groups")
                            .font(.caption)
                            .foregroundColor(.blue)
                    } else {
                        Text("All skills are tumbling/jump skills → assign to athletes")
                            .font(.caption)
                            .foregroundColor(.green)
                    }
                }
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(10)
                
                // Assignment Sections
                if hasStuntTossSkills {
                    StuntGroupSelectionSection(
                        skills: stuntTossSkills,
                        stuntGroups: Array(stuntGroups),
                        selectedStuntGroups: $selectedStuntGroups
                    )
                }
                
                if hasIndividualSkills {
                    AthleteSelectionSection(
                        skills: individualSkills,
                        athletes: Array(athletes),
                        selectedAthletes: $selectedAthletes
                    )
                }
                
                Spacer()
                
                // Assignment Button
                Button(action: performAssignment) {
                    HStack {
                        if isAssigning {
                            ProgressView()
                                .scaleEffect(0.8)
                        }
                        Text("Assign Skills")
                    }
                }
                .disabled(
                    (hasStuntTossSkills && selectedStuntGroups.isEmpty) ||
                    (hasIndividualSkills && selectedAthletes.isEmpty) ||
                    isAssigning
                )
                .buttonStyle(.borderedProminent)
                .padding()
            }
            .navigationTitle("Assign Multiple Skills")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
    
    private func performAssignment() {
        isAssigning = true
        
        Task {
            await MainActor.run {
                if hasStuntTossSkills && !selectedStuntGroups.isEmpty {
                    let selectedStuntGroupObjects = selectedStuntGroups.compactMap { stuntGroupID in
                        viewContext.object(with: stuntGroupID) as? StuntGroup
                    }
                    skillViewModel.bulkAssignStuntGroups(selectedStuntGroupObjects, to: stuntTossSkills, context: viewContext)
                }
                
                if hasIndividualSkills && !selectedAthletes.isEmpty {
                    let selectedAthleteObjects = selectedAthletes.compactMap { athleteID in
                        viewContext.object(with: athleteID) as? Athlete
                    }
                    skillViewModel.bulkAssignAthletes(selectedAthleteObjects, to: individualSkills, context: viewContext)
                }
                
                isAssigning = false
                dismiss()
            }
        }
    }
}

// MARK: - Selection Sections

struct StuntGroupSelectionSection: View {
    let skills: [Skill]
    let stuntGroups: [StuntGroup]
    @Binding var selectedStuntGroups: Set<NSManagedObjectID>
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Select Stunt Groups")
                    .font(.headline)
                    .foregroundColor(.blue)
                Spacer()
                Button(selectedStuntGroups.count == stuntGroups.count ? "Deselect All" : "Select All") {
                    if selectedStuntGroups.count == stuntGroups.count {
                        selectedStuntGroups.removeAll()
                    } else {
                        selectedStuntGroups = Set(stuntGroups.map { $0.objectID })
                    }
                }
                .font(.caption)
                .foregroundColor(.blue)
            }
            .padding(.horizontal)
            
            Text("For: \(skills.map { $0.name ?? "Unknown" }.joined(separator: ", "))")
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.horizontal)
            
            List {
                ForEach(stuntGroups, id: \.objectID) { stuntGroup in
                    StuntGroupMultiSelectionRow(
                        stuntGroup: stuntGroup,
                        isSelected: selectedStuntGroups.contains(stuntGroup.objectID),
                        onToggle: { toggleStuntGroupSelection(stuntGroup) }
                    )
                }
            }
            .frame(maxHeight: 200)
        }
    }
    
    private func toggleStuntGroupSelection(_ stuntGroup: StuntGroup) {
        if selectedStuntGroups.contains(stuntGroup.objectID) {
            selectedStuntGroups.remove(stuntGroup.objectID)
        } else {
            selectedStuntGroups.insert(stuntGroup.objectID)
        }
    }
}

struct AthleteSelectionSection: View {
    let skills: [Skill]
    let athletes: [Athlete]
    @Binding var selectedAthletes: Set<NSManagedObjectID>
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Select Athletes")
                    .font(.headline)
                    .foregroundColor(.green)
                Spacer()
                Button(selectedAthletes.count == athletes.count ? "Deselect All" : "Select All") {
                    if selectedAthletes.count == athletes.count {
                        selectedAthletes.removeAll()
                    } else {
                        selectedAthletes = Set(athletes.map { $0.objectID })
                    }
                }
                .font(.caption)
                .foregroundColor(.green)
            }
            .padding(.horizontal)
            
            Text("For: \(skills.map { $0.name ?? "Unknown" }.joined(separator: ", "))")
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.horizontal)
            
            List {
                ForEach(athletes, id: \.objectID) { athlete in
                    AthleteMultiSelectionRow(
                        athlete: athlete,
                        isSelected: selectedAthletes.contains(athlete.objectID),
                        onToggle: { toggleAthleteSelection(athlete) }
                    )
                }
            }
            .frame(maxHeight: 200)
        }
    }
    
    private func toggleAthleteSelection(_ athlete: Athlete) {
        if selectedAthletes.contains(athlete.objectID) {
            selectedAthletes.remove(athlete.objectID)
        } else {
            selectedAthletes.insert(athlete.objectID)
        }
    }
}

// MARK: - Selection Row Views

struct StuntGroupMultiSelectionRow: View {
    let stuntGroup: StuntGroup
    let isSelected: Bool
    let onToggle: () -> Void
    
    var body: some View {
        HStack {
            Button(action: onToggle) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(isSelected ? .blue : .gray)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(stuntGroup.name ?? "Unnamed Group")
                    .font(.body)
                    .fontWeight(isSelected ? .medium : .regular)
                
                if let flyer = stuntGroup.flyer {
                    Text("Flyer: \(flyer.name ?? "Unknown")")
                        .font(.caption)
                        .foregroundColor(.blue)
                }
            }
            
            Spacer()
        }
        .contentShape(Rectangle())
        .onTapGesture { onToggle() }
    }
}

struct AthleteMultiSelectionRow: View {
    let athlete: Athlete
    let isSelected: Bool
    let onToggle: () -> Void
    
    var body: some View {
        HStack {
            Button(action: onToggle) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(isSelected ? .green : .gray)
            }
            
            Text(athlete.name ?? "Unnamed Athlete")
                .font(.body)
                .fontWeight(isSelected ? .medium : .regular)
            
            Spacer()
        }
        .contentShape(Rectangle())
        .onTapGesture { onToggle() }
    }
}

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let skill1 = Skill(context: context)
    skill1.id = UUID()
    skill1.name = "Liberty"
    skill1.difficulty = "Level Appropriate"
    
    let skill2 = Skill(context: context)
    skill2.id = UUID()
    skill2.name = "Heel Stretch"
    skill2.difficulty = "Advanced Level Appropriate"
    
    return MultiSkillAssignmentView(skills: [skill1, skill2])
        .environmentObject(SkillViewModel())
        .environmentObject(StuntGroupViewModel())
}
