import SwiftUI
import CoreData

struct StuntGroupAssignmentView: View {
    let skill: Skill
    @EnvironmentObject var skillViewModel: SkillViewModel
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showingStuntGroupManagement = false
    
    @FetchRequest private var stuntGroups: FetchedResults<StuntGroup>
    
    init(skill: Skill) {
        self.skill = skill
        let team = skill.section?.routine?.team
        self._stuntGroups = FetchRequest<StuntGroup>(
            sortDescriptors: [NSSortDescriptor(keyPath: \StuntGroup.name, ascending: true)],
            predicate: team != nil ? NSPredicate(format: "team == %@", team!) : nil
        )
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                SkillHeaderView(skill: skill, skillViewModel: skillViewModel)
                
                if stuntGroups.isEmpty {
                    EmptyStuntGroupsView {
                        showingStuntGroupManagement = true
                    }
                } else {
                    StuntGroupsListView(
                        stuntGroups: Array(stuntGroups),
                        skill: skill,
                        skillViewModel: skillViewModel
                    )
                }
            }
            .navigationTitle("Assign Stunt Groups")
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
        }
    }
    
    private func getTotalStuntGroupsForSkill(_ skill: Skill) -> Int {
        guard let skillContext = skill.managedObjectContext,
              let skillName = skill.name,
              let section = skill.section else { return 0 }
        
        let request: NSFetchRequest<Skill> = Skill.fetchRequest()
        request.predicate = NSPredicate(format: "name == %@ AND section == %@ AND stuntGroup != nil", skillName, section)
        
        do {
            let stuntSkillInstances = try skillContext.fetch(request)
            let uniqueStuntGroups = Set(stuntSkillInstances.compactMap { $0.stuntGroup?.objectID })
            return uniqueStuntGroups.count
        } catch {
            print("Failed to fetch stunt skill instances: \(error)")
            return 0
        }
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
                .background(Color.gray.opacity(0.2))
                .cornerRadius(8)
            
            if skill.isSequence, let _ = skill.sequenceSkills {
                SequenceSkillsView(skill: skill, skillViewModel: skillViewModel)
            }
            
            Text("\(getTotalStuntGroupsForSkill(skill)) stunt groups assigned")
                .font(.caption)
                .foregroundColor(.blue)
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .cornerRadius(12)
        .padding(.horizontal)
    }
    
    private func getTotalStuntGroupsForSkill(_ skill: Skill) -> Int {
        guard let skillContext = skill.managedObjectContext,
              let skillName = skill.name,
              let section = skill.section else { return 0 }
        
        let request: NSFetchRequest<Skill> = Skill.fetchRequest()
        request.predicate = NSPredicate(format: "name == %@ AND section == %@ AND stuntGroup != nil", skillName, section)
        
        do {
            let stuntSkillInstances = try skillContext.fetch(request)
            let uniqueStuntGroups = Set(stuntSkillInstances.compactMap { $0.stuntGroup?.objectID })
            return uniqueStuntGroups.count
        } catch {
            return 0
        }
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
    let onManageStuntGroups: () -> Void
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "person.3.fill")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            
            Text("No stunt groups available")
                .font(.title2)
                .foregroundColor(.secondary)
            
            Text("Create stunt groups for the team first")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            Button("Manage Stunt Groups", action: onManageStuntGroups)
                .padding()
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(8)
        }
        .padding()
    }
}

struct StuntGroupsListView: View {
    let stuntGroups: [StuntGroup]
    let skill: Skill
    let skillViewModel: SkillViewModel
    
    var body: some View {
        List {
            ForEach(stuntGroups, id: \.id) { stuntGroup in
                StuntGroupRowView(
                    stuntGroup: stuntGroup,
                    skill: skill,
                    skillViewModel: skillViewModel
                )
            }
        }
        .listStyle(PlainListStyle())
    }
}

struct StuntGroupRowView: View {
    let stuntGroup: StuntGroup
    let skill: Skill
    let skillViewModel: SkillViewModel
    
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
            if isAssigned {
                skillViewModel.unassignStuntGroup(stuntGroup, from: skill)
            } else {
                skillViewModel.assignStuntGroup(stuntGroup, to: skill)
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
