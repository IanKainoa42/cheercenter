import SwiftUI
import CoreData

struct RoutineOverviewView: View {
    let team: Team
    @StateObject private var skillViewModel = SkillViewModel()
    @StateObject private var stuntGroupViewModel = StuntGroupViewModel()
    @Environment(\.managedObjectContext) private var viewContext
    
    @FetchRequest private var sections: FetchedResults<Section>
    
    init(team: Team) {
        self.team = team
        self._sections = FetchRequest<Section>(
            sortDescriptors: [NSSortDescriptor(key: "order", ascending: true)],
            predicate: NSPredicate(format: "routine.team == %@", team)
        )
    }
    
    // Computed property to get all skills from all sections
    private var allSkills: [Skill] {
        var skills: [Skill] = []
        for section in sections {
            guard !section.isFault else { continue }
            if let sectionSkills = section.skills?.allObjects as? [Skill] {
                skills.append(contentsOf: sectionSkills)
            }
        }
        return skills.sorted { ($0.name ?? "") < ($1.name ?? "") }
    }
    
    // Computed property to get skills by section
    private var skillsBySection: [(Section, [Skill])] {
        return sections.compactMap { section in
            guard !section.isFault else { return nil }
            let sectionSkills = (section.skills?.allObjects as? [Skill]) ?? []
            let sortedSkills = sectionSkills.sorted { ($0.name ?? "") < ($1.name ?? "") }
            return (section, sortedSkills)
        }
    }
    
    // Summary statistics
    private var totalSkills: Int { allSkills.count }
    private var assignedSkills: Int { allSkills.filter { isSkillAssigned($0) }.count }
    private var unassignedSkills: Int { totalSkills - assignedSkills }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Header with summary
                routineSummaryHeader
                
                // Progress overview
                progressOverview
                
                // Debug information (temporary)
                if ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1" {
                    debugAssignmentInfo
                }
                
                // Detailed sections view
                sectionsDetailView
            }
            .padding()
        }
        .navigationTitle("Routine Overview")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Refresh") {
                    viewContext.refreshAllObjects()
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSManagedObjectContextDidSave)) { _ in
            // Refresh when Core Data saves occur
            viewContext.refreshAllObjects()
        }
    }
    
    // MARK: - Header Views
    
    private var routineSummaryHeader: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Complete Routine")
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Text("\(sections.count) sections • \(totalSkills) skills")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Assignment status indicator
                VStack(alignment: .trailing, spacing: 4) {
                    HStack(spacing: 8) {
                        Circle()
                            .fill(assignedSkills == totalSkills ? .green : .orange)
                            .frame(width: 12, height: 12)
                        
                        Text("\(assignedSkills)/\(totalSkills) assigned")
                            .font(.caption)
                            .fontWeight(.medium)
                    }
                    
                    if unassignedSkills > 0 {
                        Text("\(unassignedSkills) unassigned")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }
            
            // Quick stats
            HStack(spacing: 20) {
                StatCard(
                    title: "Sections",
                    value: "\(sections.count)",
                    icon: "list.bullet.rectangle",
                    color: .blue
                )
                
                StatCard(
                    title: "Skills",
                    value: "\(totalSkills)",
                    icon: "star.fill",
                    color: .purple
                )
                
                StatCard(
                    title: "Assigned",
                    value: "\(assignedSkills)",
                    icon: "person.2.fill",
                    color: assignedSkills == totalSkills ? .green : .orange
                )
            }
        }
        .padding()
        .background(Color(UIColor.systemGray6))
        .cornerRadius(12)
    }
    
    private var progressOverview: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Assignment Progress")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
                
                Text("\(Int((Double(assignedSkills) / Double(max(totalSkills, 1))) * 100))%")
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(assignedSkills == totalSkills ? .green : .primary)
            }
            
            // Progress bar
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(Color.gray.opacity(0.3))
                        .frame(height: 8)
                        .cornerRadius(4)
                    
                    Rectangle()
                        .fill(assignedSkills == totalSkills ? .green : .blue)
                        .frame(width: geometry.size.width * (Double(assignedSkills) / Double(max(totalSkills, 1))), height: 8)
                        .cornerRadius(4)
                        .animation(.easeInOut(duration: 0.3), value: assignedSkills)
                }
            }
            .frame(height: 8)
            
            if unassignedSkills > 0 {
                Text("\(unassignedSkills) skills need assignment")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else {
                Text("All skills assigned!")
                    .font(.caption)
                    .foregroundColor(.green)
                    .fontWeight(.medium)
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
    
    // MARK: - Sections Detail View
    
    private var sectionsDetailView: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Sections & Skills")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
            }
            
            if skillsBySection.isEmpty {
                emptyRoutineView
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(Array(skillsBySection.enumerated()), id: \.offset) { index, sectionData in
                        SectionDetailCard(
                            section: sectionData.0,
                            skills: sectionData.1,
                            sectionNumber: index + 1,
                            skillViewModel: skillViewModel
                        )
                    }
                }
            }
        }
    }
    
    private var emptyRoutineView: some View {
        VStack(spacing: 16) {
            Image(systemName: "list.bullet.rectangle")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            
            Text("No sections yet")
                .font(.headline)
                .foregroundColor(.secondary)
            
            Text("Add sections and skills to build your routine")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 32)
        .frame(maxWidth: .infinity)
        .background(Color(UIColor.systemGray6))
        .cornerRadius(12)
    }
    
    // MARK: - Debug Views
    
    private var debugAssignmentInfo: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Debug Assignment Info")
                .font(.headline)
                .foregroundColor(.orange)
            
            ForEach(Array(allSkills.prefix(5)), id: \.objectID) { skill in
                VStack(alignment: .leading, spacing: 2) {
                    Text("Skill: \(skill.name ?? "Unknown")")
                        .font(.caption)
                        .fontWeight(.medium)
                    
                    Text("Is Stunt: \(skillViewModel.isStuntSkill(skill.name ?? "") ? "Yes" : "No")")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    
                    Text("Stunt Group: \(skill.stuntGroup?.name ?? "None")")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    
                    Text("Athletes: \(skill.athletes?.count ?? 0)")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    
                    Text("Is Assigned: \(isSkillAssigned(skill) ? "Yes" : "No")")
                        .font(.caption2)
                        .foregroundColor(isSkillAssigned(skill) ? .green : .red)
                        .fontWeight(.medium)
                }
                .padding(8)
                .background(Color.gray.opacity(0.1))
                .cornerRadius(6)
            }
        }
        .padding()
        .background(Color.orange.opacity(0.1))
        .cornerRadius(8)
    }
    
    // MARK: - Helper Methods
    
    private func isSkillAssigned(_ skill: Skill) -> Bool {
        // Ensure the skill object is not faulted
        guard !skill.isFault else { return false }
        
        let isStuntSkill = skillViewModel.isStuntSkill(skill.name ?? "")
        let isTossSkill = skillViewModel.isTossSkill(skill.name ?? "")
        
        if isStuntSkill || isTossSkill {
            // For stunt/toss skills, check if assigned to a stunt group
            return skill.stuntGroup != nil
        } else {
            // For individual skills, check if assigned to athletes
            let athleteCount = skill.athletes?.count ?? 0
            return athleteCount > 0
        }
    }
}

// MARK: - Supporting Views

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
            
            Text(value)
                .font(.title3)
                .fontWeight(.bold)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color.white)
        .cornerRadius(8)
        .shadow(color: .black.opacity(0.05), radius: 1, x: 0, y: 1)
    }
}

struct SectionDetailCard: View {
    let section: Section
    let skills: [Skill]
    let sectionNumber: Int
    let skillViewModel: SkillViewModel
    
    private var assignedSkillsCount: Int {
        skills.filter { skill in
            let isStuntSkill = skillViewModel.isStuntSkill(skill.name ?? "")
            let isTossSkill = skillViewModel.isTossSkill(skill.name ?? "")
            
            if isStuntSkill || isTossSkill {
                return skill.stuntGroup != nil
            } else {
                return (skill.athletes?.count ?? 0) > 0
            }
        }.count
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Section header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text("\(sectionNumber)")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                            .frame(width: 20, height: 20)
                            .background(Color.blue)
                            .clipShape(Circle())
                        
                        Text(section.name ?? "Unnamed Section")
                            .font(.headline)
                            .fontWeight(.semibold)
                    }
                    
                    Text("\(assignedSkillsCount)/\(skills.count) skills assigned")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                NavigationLink(destination: SectionDetailView(section: section)) {
                    HStack(spacing: 4) {
                        Text("View Details")
                            .font(.caption)
                            .fontWeight(.medium)
                        
                        Image(systemName: "chevron.right")
                            .font(.caption2)
                    }
                    .foregroundColor(.blue)
                }
            }
            
            // Skills list
            if skills.isEmpty {
                Text("No skills added yet")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .italic()
                    .padding(.vertical, 8)
            } else {
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 8) {
                    ForEach(skills, id: \.objectID) { skill in
                        SkillAssignmentChip(
                            skill: skill,
                            skillViewModel: skillViewModel
                        )
                    }
                }
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
}

struct SkillAssignmentChip: View {
    let skill: Skill
    let skillViewModel: SkillViewModel
    
    private var isAssigned: Bool {
        // Ensure the skill object is not faulted
        guard !skill.isFault else { return false }
        
        let isStuntSkill = skillViewModel.isStuntSkill(skill.name ?? "")
        let isTossSkill = skillViewModel.isTossSkill(skill.name ?? "")
        
        if isStuntSkill || isTossSkill {
            return skill.stuntGroup != nil
        } else {
            let athleteCount = skill.athletes?.count ?? 0
            return athleteCount > 0
        }
    }
    
    private var assignmentText: String {
        // Ensure the skill object is not faulted
        guard !skill.isFault else { return "Faulted object" }
        
        let isStuntSkill = skillViewModel.isStuntSkill(skill.name ?? "")
        let isTossSkill = skillViewModel.isTossSkill(skill.name ?? "")
        
        if isStuntSkill || isTossSkill {
            let groupType = isStuntSkill ? "stunt" : "toss"
            if let groupName = skill.stuntGroup?.name, !groupName.isEmpty {
                return "1 \(groupType) group (\(groupName))"
            } else if skill.stuntGroup != nil {
                return "1 \(groupType) group (Unknown)"
            }
            return "No assignment"
        } else {
            let athleteCount = skill.athletes?.count ?? 0
            if athleteCount > 0 {
                return "\(athleteCount) athlete\(athleteCount == 1 ? "" : "s")"
            } else {
                return "No assignment"
            }
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(skill.name ?? "Unnamed")
                    .font(.caption)
                    .fontWeight(.medium)
                    .lineLimit(1)
                
                Spacer()
                
                Circle()
                    .fill(isAssigned ? .green : .orange)
                    .frame(width: 8, height: 8)
            }
            
            Text(assignmentText)
                .font(.caption2)
                .foregroundColor(.secondary)
                .lineLimit(1)
            
            // Difficulty indicator
            Text(skill.difficulty ?? "Unknown")
                .font(.caption2)
                .foregroundColor(difficultyColor(skill.difficulty ?? ""))
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(difficultyColor(skill.difficulty ?? "").opacity(0.2))
                .cornerRadius(4)
        }
        .padding(8)
        .background(Color(UIColor.systemGray6))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(isAssigned ? Color.green.opacity(0.3) : Color.orange.opacity(0.3), lineWidth: 1)
        )
    }
    
    private func difficultyColor(_ difficulty: String) -> Color {
        switch difficulty {
        case "Level Appropriate":
            return .blue
        case "Advanced Level Appropriate":
            return .orange
        case "Elite Level Appropriate":
            return .red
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
    let context = PersistenceController.shared.container.viewContext
    let team = Team(context: context)
    team.id = UUID()
    team.name = "Sample Team"
    team.createdDate = Date()
    
    return NavigationView {
        RoutineOverviewView(team: team)
    }
}
