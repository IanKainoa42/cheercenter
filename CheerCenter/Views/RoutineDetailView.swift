import SwiftUI
import CoreData

struct SectionGroup {
    let section: Section
    let skillCount: Int
    let difficultyBreakdown: [String: Int]
    let assignmentStatus: String
}

struct RoutineDetailView: View {
    let routine: Routine
    @StateObject private var routineViewModel = RoutineViewModel()
    @StateObject private var skillViewModel = SkillViewModel()
    @StateObject private var stuntGroupViewModel = StuntGroupViewModel()
    @State private var showingAddSection = false
    @State private var newSectionName = ""
    @State private var selectedSection: Section?
    @State private var showingEditRoutine = false
    @State private var showingBulkAdd = false
    @State private var showingStuntGroupManagement = false
    @Environment(\.dismiss) private var dismiss
    
    @FetchRequest private var sections: FetchedResults<Section>
    
    init(routine: Routine) {
        self.routine = routine
        self._sections = FetchRequest<Section>(
            sortDescriptors: [NSSortDescriptor(keyPath: \Section.order, ascending: true)],
            predicate: NSPredicate(format: "routine == %@", routine)
        )
    }
    
    var body: some View {
        VStack {
            if sections.isEmpty {
                VStack(spacing: 20) {
                    Image(systemName: "list.bullet.rectangle")
                        .font(.system(size: 60))
                        .foregroundColor(.secondary)
                    
                    Text("No sections yet")
                        .font(.title2)
                        .foregroundColor(.secondary)
                    
                    Text("Add sections to build your routine")
                        .font(.body)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                    
                    Button("Add First Section") {
                        showingAddSection = true
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()
            } else {
                List {
                    ForEach(sectionGroups, id: \.section.id) { sectionGroup in
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(sectionGroup.section.name ?? "Unnamed Section")
                                    .font(.headline)
                                
                                HStack {
                                    Text("\(sectionGroup.skillCount) skills")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    
                                    if !sectionGroup.difficultyBreakdown.isEmpty {
                                        ForEach(Array(sectionGroup.difficultyBreakdown.keys.sorted()), id: \.self) { difficulty in
                                            Text("\(sectionGroup.difficultyBreakdown[difficulty] ?? 0) \(difficulty)")
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(difficultyColor(difficulty).opacity(0.2))
                                                .cornerRadius(4)
                                        }
                                    }
                                }
                                
                                if !sectionGroup.assignmentStatus.isEmpty {
                                    Text(sectionGroup.assignmentStatus)
                                        .font(.caption)
                                        .foregroundColor(.blue)
                                }
                            }
                            
                            Spacer()
                            
                            HStack(spacing: 8) {
                                Button("Edit") {
                                    selectedSection = sectionGroup.section
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                                
                                NavigationLink(destination: SectionDetailView(section: sectionGroup.section)) {
                                    Text("View")
                                        .buttonStyle(.bordered)
                                        .controlSize(.small)
                                }
                            }
                        }
                        .padding(.vertical, 4)
                        .contentShape(Rectangle())
                    }
                    .onDelete(perform: deleteSections)
                    .onMove(perform: moveSections)
                }
            }
        }
        .navigationTitle("Routine")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Menu {
                    Button("Add All Official Skills") {
                        addAllOfficialSkillsToRoutine()
                    }
                    .disabled(sections.isEmpty)
                    
                    Button("Bulk Add Skills") {
                        showingBulkAdd = true
                    }
                    .disabled(sections.isEmpty)
                    
                    Divider()
                    
                    Button("Manage Stunt Groups") {
                        showingStuntGroupManagement = true
                    }
                    .disabled(routine.team == nil)
                    
                    Button("Edit Routine") {
                        showingEditRoutine = true
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Add Section") {
                    showingAddSection = true
                }
            }
        }
        .sheet(isPresented: $showingAddSection) {
            AddSectionView(routine: routine, newSectionName: $newSectionName)
        }
        .sheet(item: $selectedSection) { section in
            EditSectionView(section: section)
        }
        .sheet(isPresented: $showingEditRoutine) {
            EditRoutineSheetView(routine: routine)
        }
        .sheet(isPresented: $showingBulkAdd) {
            if let firstSection = sections.first {
                BulkAddSkillsView(section: firstSection)
                    .environmentObject(skillViewModel)
            }
        }
        .sheet(isPresented: $showingStuntGroupManagement) {
            if let team = routine.team {
                StuntGroupManagementView(team: team)
                    .environmentObject(stuntGroupViewModel)
            }
        }
    }
    
    private var sectionGroups: [SectionGroup] {
        return sections.map { section in
            let skills = section.skills?.allObjects as? [Skill] ?? []
            let skillCount = skills.count
            
            let difficultyBreakdown = Dictionary(grouping: skills) { skill in
                skill.difficulty ?? "Unknown"
            }.mapValues { $0.count }
            
            let assignmentStatus = getAssignmentStatus(for: skills)
            
            return SectionGroup(
                section: section,
                skillCount: skillCount,
                difficultyBreakdown: difficultyBreakdown,
                assignmentStatus: assignmentStatus
            )
        }
    }
    
    private func deleteSections(offsets: IndexSet) {
        for index in offsets {
            routineViewModel.deleteSection(sections[index])
        }
    }
    
    private func moveSections(from source: IndexSet, to destination: Int) {
        var updatedSections = Array(sections)
        updatedSections.move(fromOffsets: source, toOffset: destination)
        
        for (index, section) in updatedSections.enumerated() {
            section.order = Int16(index)
        }
        
        // Save the context
        let context = PersistenceController.shared.container.viewContext
        do {
            try context.save()
        } catch {
            print("Failed to save section order: \(error)")
        }
    }
    
    private func addAllOfficialSkillsToRoutine() {
        for section in sections {
            skillViewModel.addAllOfficialSkills(to: section)
        }
    }
    
    private func getAssignmentStatus(for skills: [Skill]) -> String {
        var totalAthletes = Set<NSManagedObjectID>()
        var totalStuntGroups = Set<NSManagedObjectID>()
        
        for skill in skills {
            if let athletes = skill.athletes {
                for athlete in athletes {
                    if let athleteObj = athlete as? Athlete {
                        totalAthletes.insert(athleteObj.objectID)
                    }
                }
            }
            
            if let stuntGroup = skill.stuntGroup {
                totalStuntGroups.insert(stuntGroup.objectID)
            }
        }
        
        if totalStuntGroups.count > 0 && totalAthletes.count > 0 {
            return "\(totalStuntGroups.count) stunt groups, \(totalAthletes.count) athletes"
        } else if totalStuntGroups.count > 0 {
            return "\(totalStuntGroups.count) stunt groups"
        } else if totalAthletes.count > 0 {
            return "\(totalAthletes.count) athletes"
        } else {
            return "No assignments"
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
    let context = PersistenceController.shared.container.viewContext
    let routine = Routine(context: context)
    routine.id = UUID()
    routine.createdDate = Date()
    return RoutineDetailView(routine: routine)
}
