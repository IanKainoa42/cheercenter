import SwiftUI
import CoreData
import Foundation

enum SectionPlacement: Equatable {
    case beginning
    case after(Int16)
    case end
}

struct SectionManagementView: View {
    let routine: Routine
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @StateObject private var skillService = FlexibleSkillService()
    @State private var sectionToDelete: Int16?
    @State private var showingDeleteConfirmation = false
    @State private var sectionForSkillManagement: Int16?
    @State private var selectedSkillIDsForManagement: Set<NSManagedObjectID> = []
    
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
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                if sectionOrder.isEmpty {
                    emptyStateView
                } else {
                    List {
                        ForEach(sectionOrder, id: \.self) { sectionNumber in
                            NumberedSectionRowView(
                                sectionNumber: sectionNumber,
                                skills: groupedSkills[sectionNumber] ?? [],
                                selectedSkillIDs: sectionForSkillManagement == sectionNumber ? selectedSkillIDsForManagement : [],
                                onSelectSkill: { skill in
                                    openSectionManagement(for: sectionNumber, preselecting: [skill.objectID])
                                },
                                onManage: {
                                    openSectionManagement(for: sectionNumber, preselecting: [])
                                },
                                onDelete: {
                                    sectionToDelete = sectionNumber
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
                        addNewSection()
                    }
                }
            }
        }
        .sheet(isPresented: Binding(
            get: { sectionForSkillManagement != nil },
            set: { newValue in
                if !newValue {
                    sectionForSkillManagement = nil
                    selectedSkillIDsForManagement = []
                }
            }
        )) {
            if let sectionNumber = sectionForSkillManagement {
                SectionSkillManagementSheet(
                    sectionNumber: sectionNumber,
                    skills: groupedSkills[sectionNumber] ?? [],
                    allSections: sectionOrder,
                    initialSelection: selectedSkillIDsForManagement,
                    onMoveToSection: { selectedSkills, targetSection in
                        moveSkills(selectedSkills, to: targetSection)
                    },
                    onCreateSection: { selectedSkills, placement in
                        createSection(with: selectedSkills, placement: placement)
                    }
                )
            }
        }
        .alert("Delete Section", isPresented: $showingDeleteConfirmation) {
            Button("Cancel", role: .cancel) {
                sectionToDelete = nil
            }
            Button("Delete", role: .destructive) {
                if let sectionNumber = sectionToDelete {
                    deleteSection(sectionNumber)
                }
            }
        } message: {
            if let sectionNumber = sectionToDelete {
                let skillCount = groupedSkills[sectionNumber]?.count ?? 0
                if skillCount > 0 {
                    Text("This will delete Section \(sectionNumber) and all \(skillCount) skills in it. This action cannot be undone.")
                } else {
                    Text("This will delete Section \(sectionNumber).")
                }
            }
        }
    }
    
    private func openSectionManagement(for sectionNumber: Int16, preselecting selection: Set<NSManagedObjectID>) {
        selectedSkillIDsForManagement = selection
        sectionForSkillManagement = sectionNumber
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
                addNewSection()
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
        
        // Update section numbers to match new order
        for (index, sectionNumber) in updatedSections.enumerated() {
            let skills = groupedSkills[sectionNumber] ?? []
            for skill in skills {
                skill.sectionOrder = Int16(index)
            }
        }
        
        // Save changes
        do {
            try viewContext.save()
        } catch {
            print("Error reordering sections: \(error)")
        }
    }
    
    private func addNewSection() {
        let newSectionNumber = Int16((sectionOrder.max() ?? -1) + 1)
        
        // Create a placeholder skill to establish the section
        let placeholderSkill = Skill(context: viewContext)
        placeholderSkill.id = UUID()
        placeholderSkill.name = "New Skill"
        placeholderSkill.difficulty = "Level Appropriate"
        placeholderSkill.sectionOrder = newSectionNumber
        placeholderSkill.routine = routine
        
        do {
            try viewContext.save()
        } catch {
            print("Error adding new section: \(error)")
        }
    }
    
    private func moveSkills(_ selectedSkills: [Skill], to targetSection: Int16) {
        guard !selectedSkills.isEmpty else { return }
        
        for skill in selectedSkills {
            skill.sectionOrder = targetSection
        }
        
        do {
            try viewContext.save()
        } catch {
            print("Error moving skills between sections: \(error)")
        }
    }
    
    private func createSection(with selectedSkills: [Skill], placement: SectionPlacement) {
        guard !selectedSkills.isEmpty else { return }
        
        let allSkills = Array(skills)
        
        switch placement {
        case .beginning:
            for skill in allSkills {
                skill.sectionOrder += 1
            }
            for skill in selectedSkills {
                skill.sectionOrder = 0
            }
            
        case .end:
            let newOrder = Int16((sectionOrder.max() ?? -1) + 1)
            for skill in selectedSkills {
                skill.sectionOrder = newOrder
            }
            
        case .after(let anchorSection):
            for skill in allSkills where skill.sectionOrder > anchorSection {
                skill.sectionOrder += 1
            }
            let newOrder = anchorSection + 1
            for skill in selectedSkills {
                skill.sectionOrder = newOrder
            }
        }
        
        do {
            try viewContext.save()
        } catch {
            print("Error creating new section: \(error)")
        }
    }
    
    private func deleteSection(_ sectionNumber: Int16) {
        let skills = groupedSkills[sectionNumber] ?? []
        
        // Move skills to first section if there are other sections
        if sectionOrder.count > 1 {
            let firstSection = sectionOrder.first { $0 != sectionNumber } ?? 0
            for skill in skills {
                skill.sectionOrder = firstSection
            }
        } else {
            // Delete skills if this is the only section
            for skill in skills {
                viewContext.delete(skill)
            }
        }
        
        do {
            try viewContext.save()
        } catch {
            print("Error deleting section: \(error)")
        }
        
        sectionToDelete = nil
    }
}

struct NumberedSectionRowView: View {
    let sectionNumber: Int16
    let skills: [Skill]
    let selectedSkillIDs: Set<NSManagedObjectID>
    let onSelectSkill: (Skill) -> Void
    let onManage: () -> Void
    let onDelete: () -> Void
    
    private var assignedSkillsCount: Int {
        skills.filter { !($0.athletes?.allObjects.isEmpty ?? true) }.count
    }
    
    private var totalAthletes: Int {
        skills.compactMap { $0.athletes?.count }.reduce(0, +)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Section \(sectionNumber)")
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
                    Button("Manage") {
                        onManage()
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
            
            if !skills.isEmpty {
                SkillSegmentGrid(
                    skills: skills,
                    selectedSkillIDs: selectedSkillIDs,
                    onSelectSkill: onSelectSkill
                )
            }
        }
        .padding(.vertical, 8)
    }
}

private struct SectionSkillManagementSheet: View {
    let sectionNumber: Int16
    let skills: [Skill]
    let allSections: [Int16]
    let onMoveToSection: ([Skill], Int16) -> Void
    let onCreateSection: ([Skill], SectionPlacement) -> Void
    
    @Environment(\.dismiss) private var dismiss
    @State private var selectedSkillIDs: Set<NSManagedObjectID> = []
    @State private var placementChoice: PlacementChoice = .end
    @State private var afterTarget: Int16
    
    init(
        sectionNumber: Int16,
        skills: [Skill],
        allSections: [Int16],
        initialSelection: Set<NSManagedObjectID>,
        onMoveToSection: @escaping ([Skill], Int16) -> Void,
        onCreateSection: @escaping ([Skill], SectionPlacement) -> Void
    ) {
        self.sectionNumber = sectionNumber
        self.skills = skills
        self.allSections = allSections
        self.onMoveToSection = onMoveToSection
        self.onCreateSection = onCreateSection
        _selectedSkillIDs = State(initialValue: initialSelection.intersection(Set(skills.map { $0.objectID })))
        
        let sortedSections = allSections.sorted()
        if let matchingIndex = sortedSections.firstIndex(of: sectionNumber) {
            _afterTarget = State(initialValue: sortedSections[matchingIndex])
        } else if let last = sortedSections.last {
            _afterTarget = State(initialValue: last)
        } else {
            _afterTarget = State(initialValue: sectionNumber)
        }
    }
    
    private enum PlacementChoice: String, CaseIterable, Identifiable {
        case beginning = "Beginning"
        case after = "After Section"
        case end = "End"
        
        var id: PlacementChoice { self }
    }
    
    private var moveTargets: [Int16] {
        allSections.filter { $0 != sectionNumber }.sorted()
    }
    
    private var selectedSkills: [Skill] {
        skills.filter { selectedSkillIDs.contains($0.objectID) }
    }
    
    private var hasSelection: Bool {
        !selectedSkills.isEmpty
    }
    
    private var isAllSelected: Bool {
        !skills.isEmpty && selectedSkillIDs.count == skills.count
    }
    
    private var resolvedAfterTarget: Int16 {
        if allSections.contains(afterTarget) {
            return afterTarget
        }
        return allSections.sorted().last ?? sectionNumber
    }
    
    private var resolvedPlacement: SectionPlacement {
        switch placementChoice {
        case .beginning:
            return .beginning
        case .after:
            return .after(resolvedAfterTarget)
        case .end:
            return .end
        }
    }
    
    var body: some View {
        NavigationStack {
            SwiftUI.Form {
                SwiftUI.Section("Select Skills") {
                    if skills.isEmpty {
                        Text("No skills available in this section yet.")
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(skills, id: \.objectID) { skill in
                            Button {
                                toggleSelection(for: skill)
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(skill.name ?? "Untitled Skill")
                                        if let difficulty = skill.difficulty, !difficulty.isEmpty {
                                            Text(difficulty)
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                        }
                                    }
                                    Spacer()
                                    Image(systemName: selectedSkillIDs.contains(skill.objectID) ? "checkmark.circle.fill" : "circle")
                                        .foregroundColor(selectedSkillIDs.contains(skill.objectID) ? .accentColor : .secondary)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                
                if moveTargets.isEmpty {
                    SwiftUI.Section("Move Selected Skills") {
                        Text("Add another section to enable merging skills.")
                            .foregroundColor(.secondary)
                    }
                } else {
                    SwiftUI.Section("Move Selected Skills") {
                        if !hasSelection {
                            Text("Select at least one skill to enable moving.")
                                .foregroundColor(.secondary)
                        }
                        ForEach(moveTargets, id: \.self) { target in
                            Button {
                                handleMove(to: target)
                            } label: {
                                Text("Section \(target)")
                            }
                            .disabled(!hasSelection)
                        }
                    }
                }
                
                SwiftUI.Section("Create New Section") {
                    Picker("Placement", selection: $placementChoice) {
                        ForEach(PlacementChoice.allCases) { choice in
                            Text(choice.rawValue).tag(choice)
                        }
                    }
                    .pickerStyle(.segmented)
                    
                    if placementChoice == .after && !allSections.isEmpty {
                        Picker("Insert After", selection: $afterTarget) {
                            ForEach(allSections.sorted(), id: \.self) { section in
                                Text("Section \(section)").tag(section)
                            }
                        }
                    }
                    
                    if !hasSelection {
                        Text("Select at least one skill to create a new section.")
                            .foregroundColor(.secondary)
                    }
                    
                    Button("Create New Section") {
                        handleCreateSection()
                    }
                    .disabled(!hasSelection || (placementChoice == .after && allSections.isEmpty))
                }
            }
            .navigationTitle("Section \(sectionNumber)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .principal) {
                    if hasSelection {
                        Text("\(selectedSkills.count) selected")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if !skills.isEmpty {
                        Button(isAllSelected ? "Clear" : "Select All") {
                            toggleSelectAll()
                        }
                    }
                }
            }
        }
    }
    
    private func toggleSelection(for skill: Skill) {
        let id = skill.objectID
        if selectedSkillIDs.contains(id) {
            selectedSkillIDs.remove(id)
        } else {
            selectedSkillIDs.insert(id)
        }
    }
    
    private func toggleSelectAll() {
        if isAllSelected {
            selectedSkillIDs.removeAll()
        } else {
            selectedSkillIDs = Set(skills.map { $0.objectID })
        }
    }
    
    private func handleMove(to target: Int16) {
        guard hasSelection else { return }
        onMoveToSection(selectedSkills, target)
        dismiss()
    }
    
    private func handleCreateSection() {
        guard hasSelection else { return }
        onCreateSection(selectedSkills, resolvedPlacement)
        dismiss()
    }
}

private struct SkillSegmentGrid: View {
    let skills: [Skill]
    let selectedSkillIDs: Set<NSManagedObjectID>
    let onSelectSkill: (Skill) -> Void

    private var columns: [GridItem] {
        [GridItem(.adaptive(minimum: 100, maximum: 180), spacing: 8)]
    }

    var body: some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: 8) {
            ForEach(skills, id: \.objectID) { skill in
                SkillSegment(
                    title: skill.name ?? "Untitled Skill",
                    subtitle: skill.difficulty,
                    isSelected: selectedSkillIDs.contains(skill.objectID)
                ) {
                    onSelectSkill(skill)
                }
            }
        }
    }
}

private struct SkillSegment: View {
    let title: String
    let subtitle: String?
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(isSelected ? .white : .primary)
                    .lineLimit(2)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.caption2)
                        .foregroundColor(isSelected ? .white.opacity(0.9) : .secondary)
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isSelected ? Color.accentColor : Color.secondary.opacity(0.15))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(isSelected ? Color.accentColor : Color.secondary.opacity(0.3), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}
