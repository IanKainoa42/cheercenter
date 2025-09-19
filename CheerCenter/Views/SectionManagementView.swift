import SwiftUI
import CoreData

struct SectionManagementView: View {
    let routine: Routine
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @StateObject private var skillService = FlexibleSkillService()
    @State private var showingAddSection = false
    @State private var showingEditSection = false
    @State private var selectedSection: String?
    @State private var newSectionName = ""
    @State private var editingSectionName = ""
    @State private var sectionToDelete: String?
    @State private var showingDeleteConfirmation = false
    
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
    
    private let commonSections = [
        "Opening", "Standing Tumbling 1", "Standing Tumbling 2", 
        "Running Tumbling 1", "Running Tumbling 2", "Tosses", 
        "Jumps", "Stunts", "Max Stunt", "Pyramid 1", "Pyramid 2", "Dance",
        "Pyramid 3", "Pyramid 4", "Closing"
    ]
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                if sectionOrder.isEmpty {
                    emptyStateView
                } else {
                    List {
                        ForEach(sectionOrder, id: \.self) { sectionName in
                            SectionRowView(
                                sectionName: sectionName,
                                skills: groupedSkills[sectionName] ?? [],
                                onEdit: {
                                    selectedSection = sectionName
                                    editingSectionName = sectionName
                                    showingEditSection = true
                                },
                                onDelete: {
                                    sectionToDelete = sectionName
                                    showingDeleteConfirmation = true
                                }
                            )
                        }
                        .onMove(perform: moveSections)
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Manage Sections")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add Section") {
                        showingAddSection = true
                    }
                }
            }
        }
        .sheet(isPresented: $showingAddSection) {
            AddSectionSheet(
                routine: routine,
                existingSections: Set(sectionOrder),
                commonSections: commonSections
            )
        }
        .sheet(isPresented: $showingEditSection) {
            if let sectionName = selectedSection {
                EditSectionSheet(
                    routine: routine,
                    sectionName: sectionName,
                    newName: $editingSectionName
                )
            }
        }
        .alert("Delete Section", isPresented: $showingDeleteConfirmation) {
            Button("Cancel", role: .cancel) {
                sectionToDelete = nil
            }
            Button("Delete", role: .destructive) {
                if let sectionName = sectionToDelete {
                    deleteSection(sectionName)
                }
            }
        } message: {
            if let sectionName = sectionToDelete {
                let skillCount = groupedSkills[sectionName]?.count ?? 0
                if skillCount > 0 {
                    Text("This will delete the '\(sectionName)' section and all \(skillCount) skills in it. This action cannot be undone.")
                } else {
                    Text("This will delete the '\(sectionName)' section.")
                }
            }
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 24) {
            Image(systemName: "rectangle.stack")
                .font(.system(size: 64))
                .foregroundColor(.secondary.opacity(0.7))
            
            VStack(spacing: 8) {
                Text("No Sections Yet")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                
                Text("Add sections to organize your routine skills")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
            
            Button(action: {
                showingAddSection = true
            }) {
                Label("Add First Section", systemImage: "plus")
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
    
    private func moveSections(from source: IndexSet, to destination: Int) {
        var updatedSections = sectionOrder
        updatedSections.move(fromOffsets: source, toOffset: destination)
        
        // Use the service method to reorder sections
        skillService.reorderSections(in: routine, newOrder: updatedSections)
    }
    
    private func deleteSection(_ sectionName: String) {
        skillService.deleteSection(named: sectionName, in: routine)
        sectionToDelete = nil
    }
}

struct SectionRowView: View {
    let sectionName: String
    let skills: [Skill]
    let onEdit: () -> Void
    let onDelete: () -> Void
    
    private var assignedSkillsCount: Int {
        skills.filter { !($0.athletes?.allObjects.isEmpty ?? true) }.count
    }
    
    private var totalAthletes: Int {
        skills.compactMap { $0.athletes?.count }.reduce(0, +)
    }
    
    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(sectionName)
                    .font(.headline)
                    .foregroundColor(.primary)
                
                HStack(spacing: 12) {
                    Label("\(skills.count) skills", systemImage: "star.fill")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Label("\(assignedSkillsCount) assigned", systemImage: "person.fill")
                        .font(.caption)
                        .foregroundColor(assignedSkillsCount == skills.count && skills.count > 0 ? .green : .orange)
                    
                    if totalAthletes > 0 {
                        Label("\(totalAthletes) athletes", systemImage: "person.2.fill")
                            .font(.caption)
                            .foregroundColor(.blue)
                    }
                }
            }
            
            Spacer()
            
            HStack(spacing: 8) {
                Button(action: onEdit) {
                    Image(systemName: "pencil")
                        .font(.caption)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                
                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .font(.caption)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .foregroundColor(.red)
            }
        }
        .padding(.vertical, 8)
    }
}

struct AddSectionSheet: View {
    let routine: Routine
    let existingSections: Set<String>
    let commonSections: [String]
    @Environment(\.dismiss) private var dismiss
    @State private var selectedSections: Set<String> = []
    @State private var customSectionName = ""
    @State private var showingCustomSection = false
    @StateObject private var skillService = FlexibleSkillService()
    
    private var availableSections: [String] {
        commonSections.filter { !existingSections.contains($0) }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                if !availableSections.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Common Sections")
                            .font(.headline)
                        
                        Text("Select from commonly used routine sections")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        LazyVGrid(columns: [
                            GridItem(.flexible()),
                            GridItem(.flexible())
                        ], spacing: 8) {
                            ForEach(availableSections, id: \.self) { section in
                                SectionToggleView(
                                    sectionName: section,
                                    isSelected: selectedSections.contains(section)
                                ) {
                                    if selectedSections.contains(section) {
                                        selectedSections.remove(section)
                                    } else {
                                        selectedSections.insert(section)
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal)
                }
                
                VStack(alignment: .leading, spacing: 12) {
                    Text("Custom Section")
                        .font(.headline)
                    
                    HStack {
                        TextField("Enter custom section name", text: $customSectionName)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                        
                        Button("Add") {
                            addCustomSection()
                        }
                        .buttonStyle(.bordered)
                        .disabled(customSectionName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
                .padding(.horizontal)
                
                Spacer()
            }
            .navigationTitle("Add Sections")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add Selected") {
                        addSelectedSections()
                    }
                    .disabled(selectedSections.isEmpty && customSectionName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
    
    private func addCustomSection() {
        let trimmedName = customSectionName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedName.isEmpty && !existingSections.contains(trimmedName) {
            selectedSections.insert(trimmedName)
            customSectionName = ""
        }
    }
    
    private func addSelectedSections() {
        for sectionName in selectedSections {
            skillService.createSection(named: sectionName, in: routine)
        }
        dismiss()
    }
}

struct EditSectionSheet: View {
    let routine: Routine
    let sectionName: String
    @Binding var newName: String
    @Environment(\.dismiss) private var dismiss
    @StateObject private var skillService = FlexibleSkillService()
    @Environment(\.managedObjectContext) private var viewContext
    
    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Section Name")
                        .font(.headline)
                    
                    TextField("Enter section name", text: $newName)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                }
                .padding()
                
                Spacer()
            }
            .navigationTitle("Edit Section")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        renameSection()
                    }
                    .disabled(newName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || newName == sectionName)
                }
            }
        }
    }
    
    private func renameSection() {
        let trimmedName = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty && trimmedName != sectionName else { return }
        
        // Use the service method to rename the section
        skillService.renameSection(from: sectionName, to: trimmedName, in: routine)
        dismiss()
    }
}

#Preview {
    SectionManagementView(routine: {
        let context = PersistenceController.shared.container.viewContext
        let routine = Routine(context: context)
        routine.id = UUID()
        routine.createdDate = Date()
        return routine
    }())
}
