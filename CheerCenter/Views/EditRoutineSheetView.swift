import SwiftUI
import CoreData

struct EditRoutineSheetView: View {
    let routine: Routine
    @Environment(\.dismiss) private var dismiss
    @StateObject private var routineViewModel = RoutineViewModel()
    @Environment(\.managedObjectContext) private var viewContext
    @State private var showingAddSkill = false
    @State private var selectedSectionName = "Opening"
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
                    List {
                        ForEach(sectionOrder, id: \.self) { sectionName in
                            SwiftUI.Section(header: EnhancedSectionHeaderView(
                                sectionName: sectionName,
                                skills: groupedSkills[sectionName] ?? [],
                                skillViewModel: SkillViewModel()
                            )) {
                                ForEach(groupedSkills[sectionName] ?? [], id: \.objectID) { skill in
                                    HStack {
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(skill.name ?? "Unnamed Skill")
                                                .font(.headline)

                                            Text(skill.difficulty ?? "Unknown")
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                        }
                                        
                                        Spacer()
                                        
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
                                    .padding(.vertical, 4)
                                }
                                .onDelete { indexSet in
                                    deleteSkills(at: indexSet, in: sectionName)
                                }
                            }
                        }
                    }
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
            AddSkillView(routine: routine, sectionName: selectedSectionName)
                .environmentObject(SkillViewModel())
        }
        .sheet(isPresented: $showingSectionManagement) {
            SectionManagementView(routine: routine)
        }
    }
    
    private func deleteSkills(at indexSet: IndexSet, in sectionName: String) {
        guard let sectionSkills = groupedSkills[sectionName] else { return }
        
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