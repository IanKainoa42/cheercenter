import SwiftUI
import CoreData

struct EditRoutineSheetView: View {
    let routine: Routine
    @Environment(\.dismiss) private var dismiss
    @StateObject private var routineViewModel = RoutineViewModel()
    @Environment(\.managedObjectContext) private var viewContext
    @State private var showingAddSkill = false
    @State private var selectedSectionNumber: Int16 = 0
    @State private var showingSectionManagement = false
    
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
    
    private var groupedSkills: [Int16: [Skill]] {
        Dictionary(grouping: skills) { skill in
            skill.sectionOrder
        }
    }
    
    private var sectionOrder: [Int16] {
        return groupedSkills.keys.sorted()
    }
    
    private var skillsList: some View {
        List {
            ForEach(sectionOrder, id: \.self) { sectionNumber in
                let sectionSkills = groupedSkills[sectionNumber] ?? []
                SwiftUI.Section(header: sectionHeader(for: sectionNumber)) {
                    ForEach(sectionSkills, id: \.objectID) { skill in
                        skillRow(skill: skill)
                    }
                    .onDelete { indexSet in
                        deleteSkills(at: indexSet, in: sectionNumber)
                    }
                }
            }
        }
    }
    
    private func sectionHeader(for sectionNumber: Int16) -> some View {
        EnhancedSectionHeaderView(
            sectionNumber: sectionNumber,
            skills: groupedSkills[sectionNumber] ?? [],
            skillViewModel: SkillViewModel()
        )
    }
    
    private func skillRow(skill: Skill) -> some View {
        HStack {
            skillInfo(skill: skill)
            Spacer()
            skillStatus(skill: skill)
        }
        .padding(.vertical, 4)
    }
    
    private func skillInfo(skill: Skill) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(skill.name ?? "Unnamed Skill")
                .font(.headline)
            
            Text(skill.difficulty ?? "Unknown")
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
    
    private func skillStatus(skill: Skill) -> some View {
        HStack(spacing: 8) {
            Text("\(skill.athletes?.count ?? 0) athletes")
                .font(.caption)
                .foregroundColor(.blue)
            
            if !(skill.athletes?.allObjects.isEmpty ?? true) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.caption)
                    .foregroundColor(.green)
            }
        }
    }
    
    var body: some View {
        NavigationView {
            VStack {
                if skills.isEmpty {
                    VStack(spacing: 24) {
                        Image(systemName: "list.bullet.rectangle")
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
                            selectedSectionNumber = 0
                            showingAddSkill = true
                        }) {
                            Label("Add First Skill", systemImage: "plus")
                                .font(.headline)
                                .padding(.horizontal, 24)
                                .padding(.vertical, 12)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                    }
                    .padding(.vertical, 48)
                    .padding(.horizontal)
                } else {
                    skillsList
                }
            }
            .navigationTitle("Edit Routine")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button("Add Skill") {
                            selectedSectionNumber = 0
                            showingAddSkill = true
                        }
                        Button("Manage Sections") {
                            showingSectionManagement = true
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
        .sheet(isPresented: $showingAddSkill) {
            AddSkillView(routine: routine, sectionName: "Section \(selectedSectionNumber)")
                .environmentObject(SkillViewModel())
        }
        .sheet(isPresented: $showingSectionManagement) {
            SectionManagementView(routine: routine)
        }
    }
    
    private func deleteSkills(at indexSet: IndexSet, in sectionNumber: Int16) {
        guard let sectionSkills = groupedSkills[sectionNumber] else { return }
        
        for index in indexSet {
            let skill = sectionSkills[index]
            viewContext.delete(skill)
        }
        
        do {
            try viewContext.save()
        } catch {
            // Failed to delete skills: \(error)
        }
    }
}

#Preview {
    EditRoutineSheetView(routine: {
        let context = PersistenceController.shared.container.viewContext
        let routine = Routine(context: context)
        routine.id = UUID()
        routine.createdDate = Date()
        return routine
    }())
}