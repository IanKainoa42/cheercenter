import SwiftUI
import CoreData

struct StuntGroupAssignmentView: View {
    let skills: [Skill]
    @EnvironmentObject var skillViewModel: SkillViewModel
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @State private var showingStuntGroupManagement = false
    @State private var showingAddStuntGroup = false
    @State private var selectedStuntGroups: Set<NSManagedObjectID> = []
    
    @FetchRequest private var stuntGroups: FetchedResults<StuntGroup>
    
    init(skill: Skill) {
        self.skills = [skill]
        let team = skill.section?.routine?.team
        self._stuntGroups = FetchRequest<StuntGroup>(
            sortDescriptors: [NSSortDescriptor(keyPath: \StuntGroup.name, ascending: true)],
            predicate: team != nil ? NSPredicate(format: "team == %@", team!) : nil
        )
    }
    
    init(skills: [Skill]) {
        self.skills = skills
        let team = skills.first?.section?.routine?.team
        self._stuntGroups = FetchRequest<StuntGroup>(
            sortDescriptors: [NSSortDescriptor(keyPath: \StuntGroup.name, ascending: true)],
            predicate: team != nil ? NSPredicate(format: "team == %@", team!) : nil
        )
    }
    
    private var skill: Skill { skills.first! } // For backward compatibility
    
    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                if skills.count == 1 {
                    SkillHeaderView(skill: skill, skillViewModel: skillViewModel)
                } else {
                    MultiSkillHeaderView(skills: skills, skillViewModel: skillViewModel)
                }
                
                if stuntGroups.isEmpty {
                    EmptyStuntGroupsView(onCreateStuntGroup: {
                        showingAddStuntGroup = true
                    })
                } else {
                    StuntGroupsMultiSelectView(
                        stuntGroups: Array(stuntGroups),
                        skills: skills,
                        skillViewModel: skillViewModel,
                        viewContext: viewContext,
                        selectedStuntGroups: $selectedStuntGroups,
                        onCreateStuntGroup: {
                            showingAddStuntGroup = true
                        },
                        onAssignmentComplete: {
                            dismiss()
                        }
                    )
                }
            }
            .navigationTitle("Assign Stunt Group")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(isPresented: $showingStuntGroupManagement) {
                if let team = skill.section?.routine?.team as? Team {
                    StuntGroupManagementView(team: team)
                        .environmentObject(stuntGroupViewModel)
                }
            }
            .sheet(isPresented: $showingAddStuntGroup) {
                if let team = skill.section?.routine?.team as? Team {
                    AddStuntGroupView(team: team)
                        .environmentObject(stuntGroupViewModel)
                }
            }
        }
    }
    
    private func getTotalStuntGroupsForSkill(_ skill: Skill) -> Int {
        return skill.stuntGroup == nil ? 0 : 1
    }
}

// MARK: - Component Views

struct SkillHeaderView: View {
    let skill: Skill
    let skillViewModel: SkillViewModel
    
    var body: some View {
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
                .background(Color(UIColor.systemGray5))
                .cornerRadius(8)
            
            if skill.isSequence, let _ = skill.sequenceSkills {
                SequenceSkillsView(skill: skill, skillViewModel: skillViewModel)
            }
            
            Text("\(getTotalStuntGroupsForSkill(skill)) stunt group assigned")
                .font(.caption)
                .foregroundColor(.blue)
        }
        .padding()
        .background(Color(UIColor.systemGray6))
        .cornerRadius(12)
        .padding(.horizontal)
    }
    
    private func getTotalStuntGroupsForSkill(_ skill: Skill) -> Int {
        return skill.stuntGroup == nil ? 0 : 1
    }
}

struct SequenceSkillsView: View {
    let skill: Skill
    let skillViewModel: SkillViewModel
    
    var body: some View {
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
}

struct EmptyStuntGroupsView: View {
    let onCreateStuntGroup: () -> Void
    
    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "person.3.fill")
                .font(.system(size: 64))
                .foregroundColor(.secondary.opacity(0.7))

            VStack(spacing: 8) {
                Text("No stunt groups available")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)

                Text("Create stunt groups for the team to organize athletes for stunts")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }

            Button(action: onCreateStuntGroup) {
                Label("Create Stunt Group", systemImage: "plus")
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

struct StuntGroupsListView: View {
    let stuntGroups: [StuntGroup]
    let skill: Skill
    let skillViewModel: SkillViewModel
    let viewContext: NSManagedObjectContext
    let onCreateStuntGroup: () -> Void
    
    var body: some View {
        List {
            ForEach(stuntGroups, id: \.id) { stuntGroup in
                StuntGroupRowView(
                    stuntGroup: stuntGroup,
                    skill: skill,
                    skillViewModel: skillViewModel,
                    viewContext: viewContext
                )
            }
            
            Button(action: onCreateStuntGroup) {
                Label("Create New Group", systemImage: "plus.circle")
                    .foregroundColor(.blue)
            }
        }
        .listStyle(PlainListStyle())
    }
}

struct StuntGroupRowView: View {
    let stuntGroup: StuntGroup
    let skill: Skill
    let skillViewModel: SkillViewModel
    let viewContext: NSManagedObjectContext
    
    private var isAssigned: Bool {
        skillViewModel.isStuntGroupAssigned(stuntGroup, to: skill)
    }
    
    var body: some View {
        HStack {
            Image(systemName: isAssigned ? "checkmark.circle.fill" : "circle")
                .font(.title2)
                .foregroundColor(isAssigned ? .green : .gray)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(stuntGroup.name ?? "Unnamed Group")
                    .font(.body)
                    .fontWeight(.medium)
                
                if let flyer = stuntGroup.flyer {
                    Text("Flyer: \(flyer.name ?? "Unknown")")
                        .font(.caption)
                        .foregroundColor(.blue)
                }
                
                HStack(spacing: 12) {
                    PositionChip(position: "S", athlete: stuntGroup.spotter, color: .green)
                    PositionChip(position: "MB", athlete: stuntGroup.mainBase, color: .orange)
                    PositionChip(position: "SB", athlete: stuntGroup.sideBase, color: .purple)
                    PositionChip(position: "FS", athlete: stuntGroup.frontSpot, color: .red)
                }
            }
            
            Spacer()
            
            if isAssigned {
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
            // Defer heavy Core Data operations to avoid blocking gesture recognizer
            Task {
                await MainActor.run {
                    if isAssigned {
                        // Tapping the assigned group unassigns it
                        skillViewModel.unassignStuntGroup(stuntGroup, from: skill, context: viewContext)
                    } else {
                        // Tapping a new group assigns it (this will replace any existing assignment)
                        skillViewModel.assignStuntGroup(stuntGroup, to: skill, context: viewContext)
                    }
                }
            }
        }
    }
}

struct PositionChip: View {
    let position: String
    let athlete: Athlete?
    let color: Color
    
    var body: some View {
        if let athlete = athlete {
            Text("\(position): \(athlete.name ?? "?")")
                .font(.caption2)
                .foregroundColor(color)
        }
    }
}

struct MultiSkillHeaderView: View {
    let skills: [Skill]
    let skillViewModel: SkillViewModel
    
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text("Assigning \(skills.count) Skills")
                    .font(.title2)
                    .fontWeight(.bold)
                
                Image(systemName: "person.3.fill")
                    .foregroundColor(.blue)
            }
            
            Text("All selected skills are stunt/toss skills")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(Color(UIColor.systemGray5))
                .cornerRadius(8)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(skills, id: \.objectID) { skill in
                        VStack(spacing: 2) {
                            Text(skill.name ?? "Unknown")
                                .font(.caption2)
                                .lineLimit(1)
                            Text(skill.difficulty ?? "Unknown")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(6)
                    }
                }
                .padding(.horizontal)
            }
        }
        .padding()
        .background(Color(UIColor.systemGray6))
        .cornerRadius(12)
        .padding(.horizontal)
    }
}

struct StuntGroupsMultiSelectView: View {
    let stuntGroups: [StuntGroup]
    let skills: [Skill]
    let skillViewModel: SkillViewModel
    let viewContext: NSManagedObjectContext
    @Binding var selectedStuntGroups: Set<NSManagedObjectID>
    let onCreateStuntGroup: () -> Void
    let onAssignmentComplete: () -> Void
    
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text("Select Stunt Groups")
                    .font(.headline)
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
            
            List {
                ForEach(stuntGroups, id: \.id) { stuntGroup in
                    StuntGroupMultiSelectRow(
                        stuntGroup: stuntGroup,
                        skills: skills,
                        skillViewModel: skillViewModel,
                        viewContext: viewContext,
                        isSelected: selectedStuntGroups.contains(stuntGroup.objectID),
                        onToggle: { toggleStuntGroupSelection(stuntGroup) }
                    )
                }
                
                Button(action: onCreateStuntGroup) {
                    Label("Create New Group", systemImage: "plus.circle")
                        .foregroundColor(.blue)
                }
            }
            .listStyle(PlainListStyle())
            
            if !selectedStuntGroups.isEmpty {
                Button("Assign to \(selectedStuntGroups.count) Group\(selectedStuntGroups.count == 1 ? "" : "s")") {
                    performAssignment()
                }
                .buttonStyle(.borderedProminent)
                .padding()
            }
        }
    }
    
    private func toggleStuntGroupSelection(_ stuntGroup: StuntGroup) {
        if selectedStuntGroups.contains(stuntGroup.objectID) {
            selectedStuntGroups.remove(stuntGroup.objectID)
        } else {
            selectedStuntGroups.insert(stuntGroup.objectID)
        }
    }
    
    private func performAssignment() {
        let selectedStuntGroupObjects = selectedStuntGroups.compactMap { stuntGroupID in
            viewContext.object(with: stuntGroupID) as? StuntGroup
        }
        skillViewModel.bulkAssignStuntGroups(selectedStuntGroupObjects, to: skills, context: viewContext)
        onAssignmentComplete()
    }
}

struct StuntGroupMultiSelectRow: View {
    let stuntGroup: StuntGroup
    let skills: [Skill]
    let skillViewModel: SkillViewModel
    let viewContext: NSManagedObjectContext
    let isSelected: Bool
    let onToggle: () -> Void
    
    private var isAssignedToAnySkill: Bool {
        skills.contains { skill in
            skillViewModel.isStuntGroupAssigned(stuntGroup, to: skill)
        }
    }
    
    var body: some View {
        HStack {
            Button(action: onToggle) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(isSelected ? .blue : .gray)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(stuntGroup.name ?? "Unnamed Group")
                    .font(.body)
                    .fontWeight(.medium)
                
                if let flyer = stuntGroup.flyer {
                    Text("Flyer: \(flyer.name ?? "Unknown")")
                        .font(.caption)
                        .foregroundColor(.blue)
                }
                
                HStack(spacing: 12) {
                    PositionChip(position: "S", athlete: stuntGroup.spotter, color: .green)
                    PositionChip(position: "MB", athlete: stuntGroup.mainBase, color: .orange)
                    PositionChip(position: "SB", athlete: stuntGroup.sideBase, color: .purple)
                    PositionChip(position: "FS", athlete: stuntGroup.frontSpot, color: .red)
                }
            }
            
            Spacer()
            
            if isAssignedToAnySkill {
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
        .onTapGesture { onToggle() }
    }
}

#Preview {
    StuntGroupAssignmentView(skill: {
        let context = PersistenceController.shared.container.viewContext
        let skill = Skill(context: context)
        skill.id = UUID()
        skill.name = "Liberty"
        skill.difficulty = "Intermediate"
        return skill
    }())
    .environmentObject(SkillViewModel())
    .environmentObject(StuntGroupViewModel())
}
