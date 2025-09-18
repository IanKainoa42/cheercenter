import SwiftUI
import CoreData
import Foundation

/// New flexible routine view that groups skills by section metadata instead of using Section entities
struct FlexibleRoutineView: View {
    let routine: Routine
    @StateObject private var skillViewModel = SkillViewModel()
    @Environment(\.managedObjectContext) private var viewContext
    @State private var showingAddSkill = false
    @State private var showingBulkAdd = false
    @State private var showingEditSkill = false
    @State private var showingAthleteAssignment = false
    @State private var selectedSkill: Skill?
    @State private var skillToEdit: Skill?
    @State private var skillToAssign: Skill?
    @State private var selectedSectionName = "Opening"
    
    @FetchRequest private var skills: FetchedResults<Skill>
    
    init(routine: Routine) {
        self.routine = routine
        self._skills = FetchRequest<Skill>(
            sortDescriptors: [
                NSSortDescriptor(keyPath: \Skill.sectionOrder, ascending: true),
                NSSortDescriptor(keyPath: \Skill.name, ascending: true)
            ],
            predicate: NSPredicate(format: "routine == %@", routine)
        )
    }
    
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
    
    var body: some View {
        NavigationView {
            VStack {
                if skills.isEmpty {
                    VStack(spacing: 24) {
                        Image(systemName: "star")
                            .font(.system(size: 64))
                            .foregroundColor(.secondary.opacity(0.7))

                        VStack(spacing: 8) {
                            Text("No skills yet")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(.primary)

                            Text("Add skills to build your routine")
                                .font(.body)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 32)
                        }

                        Button(action: {
                            selectedSectionName = "Opening"
                            showingAddSkill = true
                        }) {
                            Label("Add First Skill", systemImage: "plus.square.on.square")
                                .font(.headline)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 10)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.regular)
                    }
                    .padding(.vertical, 48)
                    .padding(.horizontal)
                } else {
                    List {
                        ForEach(sectionOrder, id: \.self) { sectionName in
                            SwiftUI.Section(header: SectionHeaderView(sectionName: sectionName)) {
                                ForEach(groupedSkills[sectionName] ?? [], id: \.objectID) { skill in
                                    FlexibleSkillRowView(
                                        skill: skill,
                                        onEdit: {
                                            print("Edit button tapped for skill: \(skill.name ?? "Unknown")")
                                            skillToEdit = skill
                                            print("DEBUG: skillToEdit set to: \(skillToEdit?.name ?? "nil")")
                                            showingEditSkill = true
                                        },
                                        onAssignAthletes: {
                                            print("Assign Athletes button tapped for skill: \(skill.name ?? "Unknown")")
                                            skillToAssign = skill
                                            print("DEBUG: skillToAssign set to: \(skillToAssign?.name ?? "nil")")
                                            showingAthleteAssignment = true
                                        }
                                    )
                                    .environmentObject(skillViewModel)
                                }
                                .onDelete { indexSet in
                                    deleteSkills(at: indexSet, in: sectionName)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Routine")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button("Add Skill") {
                            selectedSectionName = "Opening"
                            showingAddSkill = true
                        }
                        Button("Bulk Add Skills") {
                            selectedSectionName = "Opening"
                            showingBulkAdd = true
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
        .sheet(isPresented: $showingAddSkill) {
            AddSkillView(routine: routine, sectionName: selectedSectionName)
                .environmentObject(skillViewModel)
        }
        .sheet(isPresented: $showingBulkAdd) {
            BulkAddSkillsView(routine: routine, sectionName: selectedSectionName)
                .environmentObject(skillViewModel)
        }
        .sheet(isPresented: $showingEditSkill) {
            if let skill = skillToEdit {
                EditSkillView(skill: skill)
                    .environmentObject(skillViewModel)
            } else {
                VStack {
                    Text("No skill selected")
                        .font(.title2)
                        .padding()
                    Button("Close") {
                        showingEditSkill = false
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
        .sheet(isPresented: $showingAthleteAssignment) {
            if let skill = skillToAssign {
                SkillAssignmentView(skill: skill)
                    .environmentObject(skillViewModel)
            } else {
                VStack {
                    Text("No skill selected")
                        .font(.title2)
                        .padding()
                    Button("Close") {
                        showingAthleteAssignment = false
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
        .onChange(of: showingEditSkill) { oldValue, newValue in
            if newValue {
                print("DEBUG: Edit sheet opening, skillToEdit: \(skillToEdit?.name ?? "nil")")
            }
        }
        .onChange(of: showingAthleteAssignment) { oldValue, newValue in
            if newValue {
                print("DEBUG: Athlete assignment sheet opening, skillToAssign: \(skillToAssign?.name ?? "nil")")
            }
        }
    }
    
    private func deleteSkills(at indexSet: IndexSet, in sectionName: String) {
        guard let sectionSkills = groupedSkills[sectionName] else { return }
        
        for index in indexSet {
            let skill = sectionSkills[index]
            skillViewModel.deleteSkill(skill, context: viewContext)
        }
    }
}

/// Header view for each section
struct SectionHeaderView: View {
    let sectionName: String
    
    var body: some View {
        HStack {
            Text(sectionName)
                .font(.headline)
                .foregroundColor(.primary)
            
            Spacer()
            
            // Add specialized features based on section type
            if sectionName.lowercased().contains("jump") {
                Button("Jump Slots") {
                    // TODO: Implement jump slots management
                    // This could show a view for managing jump positions/slots
                }
                .font(.caption)
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .padding(.vertical, 4)
    }
}

/// Enhanced skill row view for flexible routine
struct FlexibleSkillRowView: View {
    let skill: Skill
    let onEdit: () -> Void
    let onAssignAthletes: () -> Void
    @EnvironmentObject var skillViewModel: SkillViewModel
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(skill.name ?? "Unnamed Skill")
                    .font(.headline)
                
                HStack {
                    Text(skill.difficulty ?? "Unknown")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(difficultyColor(skill.difficulty ?? "").opacity(0.2))
                        .cornerRadius(4)
                    
                    Text(getAssignmentText(for: skill))
                        .font(.caption)
                        .foregroundColor(.blue)
                }
            }
            
            Spacer()
            
            HStack(spacing: 8) {
                Button("Assign Athletes") {
                    onAssignAthletes()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .foregroundColor(.blue)
                
                Button("Edit") {
                    onEdit()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .padding(.vertical, 4)
    }
    
    private func getAssignmentText(for skill: Skill) -> String {
        let athleteCount = skill.athletes?.count ?? 0
        if athleteCount > 0 {
            return "\(athleteCount) athlete\(athleteCount == 1 ? "" : "s")"
        }
        return "No athletes assigned"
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
    FlexibleRoutineView(routine: {
        let context = PersistenceController.shared.container.viewContext
        let routine = Routine(context: context)
        routine.id = UUID()
        routine.createdDate = Date()
        return routine
    }())
}
