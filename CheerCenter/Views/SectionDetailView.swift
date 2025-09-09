import SwiftUI
import CoreData

struct SkillGroup {
    let name: String
    let difficulty: String
    let count: Int
    let skills: [Skill]
}

struct SectionDetailView: View {
    let section: Section
    @StateObject private var skillViewModel = SkillViewModel()
    @StateObject private var stuntGroupViewModel = StuntGroupViewModel()
    @State private var showingAddSkill = false
    @State private var selectedSkill: Skill?
    @State private var showingEditSection = false
    @State private var editingSkill: Skill?
    @State private var showingBulkAdd = false
    @State private var showingStuntGroupManagement = false
    
    @FetchRequest private var skills: FetchedResults<Skill>
    
    init(section: Section) {
        self.section = section
        self._skills = FetchRequest<Skill>(
            sortDescriptors: [NSSortDescriptor(keyPath: \Skill.name, ascending: true)],
            predicate: NSPredicate(format: "section == %@", section)
        )
    }
    
    var body: some View {
        VStack {
            if skills.isEmpty {
                VStack(spacing: 20) {
                    Image(systemName: "star")
                        .font(.system(size: 60))
                        .foregroundColor(.secondary)
                    
                    Text("No skills yet")
                        .font(.title2)
                        .foregroundColor(.secondary)
                    
                    Text("Add skills to this section")
                        .font(.body)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
            } else {
                List {
                    ForEach(groupedSkills, id: \.name) { skillGroup in
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(skillGroup.name)
                                    .font(.headline)
                                
                                HStack {
                                    Text(skillGroup.difficulty)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 2)
                                        .background(difficultyColor(skillGroup.difficulty).opacity(0.2))
                                        .cornerRadius(4)
                                    
                                    Text(getAssignmentText(for: skillGroup))
                                        .font(.caption)
                                        .foregroundColor(.blue)
                                }
                            }
                            
                            Spacer()
                            
                            HStack(spacing: 8) {
                                Button("Edit") {
                                    editingSkill = skillGroup.skills.first
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                                
                                Button("Assign") {
                                    selectedSkill = skillGroup.skills.first
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                            }
                        }
                        .padding(.vertical, 4)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            selectedSkill = skillGroup.skills.first
                        }
                    }
                    .onDelete(perform: deleteSkillGroup)
                }
            }
        }
        .navigationTitle(section.name ?? "Section")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Menu {
                    Button("Add All Official Skills") {
                        skillViewModel.addAllOfficialSkills(to: section)
                    }
                    .disabled(!skills.isEmpty)
                    
                    Button("Bulk Add Skills") {
                        showingBulkAdd = true
                    }
                    
                    Divider()
                    
                    Button("Manage Stunt Groups") {
                        showingStuntGroupManagement = true
                    }
                    
                    Button("Edit Section") {
                        showingEditSection = true
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Add Skill") {
                    showingAddSkill = true
                }
            }
        }
        .sheet(isPresented: $showingAddSkill) {
            AddSkillView(section: section)
                .environmentObject(skillViewModel)
        }
        .sheet(item: $selectedSkill) { skill in
            SkillAssignmentView(skill: skill)
                .environmentObject(skillViewModel)
                .environmentObject(stuntGroupViewModel)
        }
        .sheet(isPresented: $showingEditSection) {
            EditSectionView(section: section)
        }
        .sheet(isPresented: $showingBulkAdd) {
            BulkAddSkillsView(section: section)
                .environmentObject(skillViewModel)
        }
        .sheet(item: $editingSkill) { skill in
            EditSkillView(skill: skill)
                .environmentObject(skillViewModel)
        }
        .sheet(isPresented: $showingStuntGroupManagement) {
            if let team = section.routine?.team {
                StuntGroupManagementView(team: team as NSManagedObject)
                    .environmentObject(stuntGroupViewModel)
            }
        }
    }
    
    private var groupedSkills: [SkillGroup] {
        let grouped = Dictionary(grouping: skills) { skill in
            skill.name ?? "Unnamed Skill"
        }
        
        return grouped.map { name, skills in
            SkillGroup(
                name: name,
                difficulty: skills.first?.difficulty ?? "Unknown",
                count: skills.count,
                skills: skills
            )
        }.sorted { $0.name < $1.name }
    }
    
    private func deleteSkillGroup(offsets: IndexSet) {
        for index in offsets {
            let skillGroup = groupedSkills[index]
            for skill in skillGroup.skills {
                skillViewModel.deleteSkill(skill)
            }
        }
    }
    
    private func getTotalAthletesForSkillGroup(_ skillGroup: SkillGroup) -> Int {
        // Count unique athletes across all skill instances in this group
        var uniqueAthletes = Set<NSManagedObjectID>()
        for skill in skillGroup.skills {
            if let athletes = skill.athletes {
                for athlete in athletes {
                    if let athleteObj = athlete as? Athlete {
                        uniqueAthletes.insert(athleteObj.objectID)
                    }
                }
            }
        }
        return uniqueAthletes.count
    }
    
    private func getTotalStuntGroupsForSkillGroup(_ skillGroup: SkillGroup) -> Int {
        // Count unique stunt groups across all skill instances in this group
        var uniqueStuntGroups = Set<NSManagedObjectID>()
        for skill in skillGroup.skills {
            if let stuntGroup = skill.stuntGroup {
                uniqueStuntGroups.insert(stuntGroup.objectID)
            }
        }
        return uniqueStuntGroups.count
    }
    
    private func getAssignmentText(for skillGroup: SkillGroup) -> String {
        let isStuntSkill = skillViewModel.isStuntSkill(skillGroup.name)
        
        if isStuntSkill {
            let stuntGroupCount = getTotalStuntGroupsForSkillGroup(skillGroup)
            let athleteCount = getTotalAthletesForSkillGroup(skillGroup)
            
            if stuntGroupCount > 0 && athleteCount > 0 {
                return "\(stuntGroupCount) stunt groups, \(athleteCount) athletes"
            } else if stuntGroupCount > 0 {
                return "\(stuntGroupCount) stunt groups"
            } else if athleteCount > 0 {
                return "\(athleteCount) athletes"
            } else {
                return "No assignments"
            }
        } else {
            let athleteCount = getTotalAthletesForSkillGroup(skillGroup)
            return "\(athleteCount) athletes"
        }
    }
    
    private func difficultyColor(_ difficulty: String) -> Color {
        switch difficulty {
        case "Beginner":
            return .green
        case "Intermediate":
            return .yellow
        case "Advanced":
            return .orange
        case "Elite":
            return .red
        default:
            return .gray
        }
    }
}

#Preview {
    SectionDetailView(section: {
        let context = PersistenceController.shared.container.viewContext
        let section = Section(context: context)
        section.id = UUID()
        section.name = "Opening"
        section.order = 0
        return section
    }())
}

