import SwiftUI
import CoreData

struct RoutineOverviewView: View {
    let team: Team
    @StateObject private var skillViewModel = SkillViewModel()
    @StateObject private var stuntGroupViewModel = StuntGroupViewModel()
    @Environment(\.managedObjectContext) private var viewContext
    
    @FetchRequest private var skills: FetchedResults<Skill>
    
    init(team: Team) {
        self.team = team
        self._skills = FetchRequest<Skill>(
            sortDescriptors: [
                NSSortDescriptor(keyPath: \Skill.sectionOrder, ascending: true),
                NSSortDescriptor(keyPath: \Skill.name, ascending: true)
            ],
            predicate: NSPredicate(format: "routine.team == %@", team)
        )
    }
    
    // Computed property to get skills grouped by section
    private var groupedSkills: [String: [Skill]] {
        Dictionary(grouping: skills) { skill in
            skill.sectionName ?? "Unassigned"
        }
    }
    
    private var sectionOrder: [String] {
        let sections = groupedSkills.keys.sorted { first, second in
            let order1 = skills.first { $0.sectionName == first }?.sectionOrder ?? 0
            let order2 = skills.first { $0.sectionName == second }?.sectionOrder ?? 0
            return order1 < order2
        }
        return sections
    }
    
    // Summary statistics
    private var totalSkills: Int { skills.count }
    private var assignedSkills: Int { skills.filter { isSkillAssigned($0) }.count }
    private var unassignedSkills: Int { totalSkills - assignedSkills }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Header with summary
                VStack(spacing: 16) {
                    Text("Routine Overview")
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    HStack(spacing: 20) {
                        StatCard(title: "Total Skills", value: "\(totalSkills)", color: .blue)
                        StatCard(title: "Assigned", value: "\(assignedSkills)", color: .green)
                        StatCard(title: "Unassigned", value: "\(unassignedSkills)", color: .orange)
                    }
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(12)
                .padding(.horizontal)
                
                // Skills by section
                if skills.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "list.bullet.rectangle")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary.opacity(0.7))
                        
                        Text("No skills yet")
                            .font(.headline)
                            .foregroundColor(.primary)
                        
                        Text("Add skills to start building your routine")
                            .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.vertical, 48)
                    .padding(.horizontal)
                } else {
                    LazyVStack(spacing: 12) {
                        ForEach(sectionOrder, id: \.self) { sectionName in
                            SectionCard(
                                sectionName: sectionName,
                                skills: groupedSkills[sectionName] ?? [],
                                skillViewModel: skillViewModel
                            )
                        }
                    }
                    .padding(.horizontal)
                }
            }
        }
        .navigationTitle("Routine Overview")
        .navigationBarTitleDisplayMode(.large)
    }
    
    private func isSkillAssigned(_ skill: Skill) -> Bool {
        let isStuntSkill = skillViewModel.isStuntSkill(skill.name ?? "")
        let isTossSkill = skillViewModel.isTossSkill(skill.name ?? "")
        
        if isStuntSkill || isTossSkill {
            return skill.stuntGroup != nil
        } else {
            return !(skill.athletes?.allObjects.isEmpty ?? true)
        }
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(8)
    }
}

struct SectionCard: View {
    let sectionName: String
    let skills: [Skill]
    let skillViewModel: SkillViewModel
    
    private var assignedSkillsCount: Int {
        skills.filter { skill in
            let isStuntSkill = skillViewModel.isStuntSkill(skill.name ?? "")
            let isTossSkill = skillViewModel.isTossSkill(skill.name ?? "")
            
            if isStuntSkill || isTossSkill {
                return skill.stuntGroup != nil
            } else {
                return !(skill.athletes?.allObjects.isEmpty ?? true)
            }
        }.count
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(sectionName)
                        .font(.headline)
                        .fontWeight(.semibold)
                    
                    Text("\(assignedSkillsCount)/\(skills.count) assigned")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                NavigationLink(destination: FlexibleRoutineView(routine: skills.first?.routine! ?? Routine())) {
                    HStack(spacing: 4) {
                        Text("View Details")
                            .font(.caption)
                            .fontWeight(.medium)
                        
                        Image(systemName: "chevron.right")
                            .font(.caption2)
                    }
                }
                .buttonStyle(PlainButtonStyle())
            }
            
            // Skills preview
            if !skills.isEmpty {
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 8) {
                    ForEach(Array(skills.prefix(4)), id: \.objectID) { skill in
                        SkillChipView(skill: skill, skillViewModel: skillViewModel)
                    }
                    
                    if skills.count > 4 {
                        Text("+\(skills.count - 4)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color(.systemGray5))
                            .cornerRadius(6)
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
    }
}

struct SkillChipView: View {
    let skill: Skill
    let skillViewModel: SkillViewModel
    
    private var isAssigned: Bool {
        let isStuntSkill = skillViewModel.isStuntSkill(skill.name ?? "")
        let isTossSkill = skillViewModel.isTossSkill(skill.name ?? "")
        
        if isStuntSkill || isTossSkill {
            return skill.stuntGroup != nil
        } else {
            return !(skill.athletes?.allObjects.isEmpty ?? true)
        }
    }
    
    var body: some View {
        HStack(spacing: 4) {
            Text(skill.name ?? "Unknown")
                .font(.caption)
                .lineLimit(1)
            
            if let difficulty = skill.difficulty {
                Text(difficulty)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            
            if isAssigned {
                Image(systemName: "checkmark.circle.fill")
                    .font(.caption2)
                    .foregroundColor(.green)
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 4)
        .background(isAssigned ? Color.green.opacity(0.1) : Color(.systemGray5))
        .cornerRadius(6)
    }
}

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let team = Team(context: context)
    team.id = UUID()
    team.name = "Preview Team"
    
    return RoutineOverviewView(team: team)
}