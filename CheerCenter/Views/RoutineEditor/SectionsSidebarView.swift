import SwiftUI
import CoreData

/// Left sidebar showing sections with add/delete/drag-to-reorder functionality
struct SectionsSidebarView: View {
    let routine: Routine
    let sectionOrder: [Int16]
    let groupedSkills: [Int16: [Skill]]
    @Binding var selectedSection: Int16?
    let onSectionSelected: (Int16) -> Void
    
    @Environment(\.managedObjectContext) private var viewContext
    @State private var sectionToDelete: Int16?
    @State private var showingDeleteConfirmation = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Sections")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
                
                Button(action: addNewSection) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                        .foregroundColor(.accentColor)
                }
                .buttonStyle(.plain)
            }
            .padding()
            
            Divider()
            
            // Sections list
            if sectionOrder.isEmpty {
                emptyStateView
            } else {
                List {
                    ForEach(sectionOrder, id: \.self) { sectionNumber in
                        SectionRowView(
                            sectionNumber: sectionNumber,
                            skills: groupedSkills[sectionNumber] ?? [],
                            isSelected: selectedSection == sectionNumber,
                            onTap: {
                                onSectionSelected(sectionNumber)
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
        .navigationTitle("Sections")
        .navigationBarTitleDisplayMode(.inline)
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
    
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "rectangle.stack")
                .font(.system(size: 48))
                .foregroundColor(.secondary.opacity(0.7))
            
            Text("No Sections")
                .font(.headline)
                .foregroundColor(.secondary)
            
            Text("Add sections to organize your routine")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            Button("Add First Section") {
                addNewSection()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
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
            // Select the new section
            onSectionSelected(newSectionNumber)
        } catch {
            print("Error adding new section: \(error)")
        }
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
    
    private func renumberAllSections() {
        // Get all skills from the routine
        let allSkills = routine.skills?.allObjects as? [Skill] ?? []
        
        // Group skills by their current section order
        let currentGroupedSkills = Dictionary(grouping: allSkills) { skill in
            skill.sectionOrder
        }
        
        // Get sorted section numbers
        let sortedSections = currentGroupedSkills.keys.sorted()
        
        // Renumber sections sequentially starting from 0
        for (newIndex, oldSectionNumber) in sortedSections.enumerated() {
            let skills = currentGroupedSkills[oldSectionNumber] ?? []
            for skill in skills {
                skill.sectionOrder = Int16(newIndex)
            }
        }
        
        // Save changes
        do {
            try viewContext.save()
        } catch {
            print("Error renumbering sections: \(error)")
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
            
            // Renumber all sections to be sequential (0, 1, 2, 3...)
            renumberAllSections()
            
            // Clear selection if we deleted the selected section
            if selectedSection == sectionNumber {
                selectedSection = nil
            }
        } catch {
            print("Error deleting section: \(error)")
        }
        
        sectionToDelete = nil
    }
}

// MARK: - Section Row View

private struct SectionRowView: View {
    let sectionNumber: Int16
    let skills: [Skill]
    let isSelected: Bool
    let onTap: () -> Void
    let onDelete: () -> Void
    
    private var assignedSkillsCount: Int {
        skills.filter { !($0.athletes?.allObjects.isEmpty ?? true) }.count
    }
    
    private var skillInstancesCount: Int {
        // Calculate total skill instances across all skills in this section
        skills.reduce(0) { total, skill in
            if skillViewModel.isStuntSkill(skill.name ?? "") || skillViewModel.isTossSkill(skill.name ?? "") {
                // For stunt/toss skills: count stunt groups
                if skill.attemptCount > 1 {
                    return total + skillViewModel.getAssignedAttemptsCount(skill)
                } else {
                    return total + (skill.stuntGroups?.count ?? 0)
                }
            } else {
                // For individual skills: count athletes
                return total + (skill.athletes?.count ?? 0)
            }
        }
    }
    
    @EnvironmentObject private var skillViewModel: SkillViewModel
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                // Section number indicator
                VStack {
                    Text("\(sectionNumber)")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(isSelected ? .white : .accentColor)
                }
                .frame(width: 32, height: 32)
                .background(
                    Circle()
                        .fill(isSelected ? Color.accentColor : Color.accentColor.opacity(0.1))
                )
                
                // Section info
                VStack(alignment: .leading, spacing: 4) {
                    Text("Section \(sectionNumber)")
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(isSelected ? .white : .primary)
                    
                    HStack(spacing: 8) {
                        Label("\(skills.count)", systemImage: "star.fill")
                            .font(.caption)
                            .foregroundColor(isSelected ? .white.opacity(0.8) : .secondary)
                        
                        Label("\(assignedSkillsCount)", systemImage: "person.fill")
                            .font(.caption)
                            .foregroundColor(
                                assignedSkillsCount == skills.count && skills.count > 0 
                                    ? (isSelected ? .green : .green) 
                                    : (isSelected ? .orange : .orange)
                            )
                        
                        if skillInstancesCount > 0 {
                            Label("\(skillInstancesCount)", systemImage: "person.2.fill")
                                .font(.caption)
                                .foregroundColor(isSelected ? .white.opacity(0.8) : .blue)
                        }
                    }
                }
                
                Spacer()
                
                // Delete button
                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .font(.caption)
                        .foregroundColor(.red)
                }
                .buttonStyle(.plain)
                .opacity(isSelected ? 0.7 : 1.0)
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 12)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? Color.accentColor : Color.clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.accentColor : Color.secondary.opacity(0.2), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}
