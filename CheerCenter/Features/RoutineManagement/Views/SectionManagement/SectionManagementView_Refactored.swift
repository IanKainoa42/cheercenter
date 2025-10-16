import CoreData
import Foundation
import SwiftUI

// MARK: - Section Management View

struct SectionManagementView: View {
    let routine: Routine
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @StateObject private var skillService = SkillManagementService()
    @State private var sectionToDelete: Int16?
    @State private var showingDeleteConfirmation = false
    @State private var sectionForSkillManagement: Int16?
    @State private var selectedSkillIDsForManagement: Set<NSManagedObjectID> = []
    
    @FetchRequest private var skills: FetchedResults<Skill>
    
    init(routine: Routine) {
        self.routine = routine
        self._skills = CoreDataRequestBuilder.createSkillFetchRequestWithCustomSort(for: routine)
    }
    
    private var groupedSkills: [Int16: [Skill]] {
        Dictionary(grouping: skills) { skill in
            skill.sectionOrder
        }
    }
    
    private var sectionOrder: [Int16] {
        groupedSkills.keys.sorted()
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
                                    if selectedSkillIDsForManagement.contains(skill.objectID) {
                                        selectedSkillIDsForManagement.remove(skill.objectID)
                                    } else {
                                        selectedSkillIDsForManagement.insert(skill.objectID)
                                    }
                                },
                                onManage: {
                                    openSectionManagement(for: sectionNumber, preselecting: selectedSkillIDsForManagement)
                                },
                                onDelete: {
                                    sectionToDelete = sectionNumber
                                    showingDeleteConfirmation = true
                                }
                            )
                            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                        }
                        .onMove(perform: moveSections)
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Section Management")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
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
            set: { if !$0 { sectionForSkillManagement = nil } }
        )) {
            if let sectionNumber = sectionForSkillManagement {
                SectionSkillManagementSheet(
                    sectionNumber: sectionNumber,
                    skills: groupedSkills[sectionNumber] ?? [],
                    allSections: sectionOrder,
                    initialSelection: selectedSkillIDsForManagement,
                    onMoveToSection: moveSkills,
                    onCreateSection: createSection
                )
            }
        }
        .alert("Delete Section", isPresented: $showingDeleteConfirmation) {
            Button("Delete", role: .destructive) {
                if let sectionNumber = sectionToDelete {
                    deleteSection(sectionNumber)
                }
            }
            Button("Cancel", role: .cancel) {
                sectionToDelete = nil
            }
        } message: {
            Text("Are you sure you want to delete this section? This action cannot be undone.")
        }
    }
    
    // MARK: - Private Views
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "list.bullet.rectangle")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            
            Text("No Sections Yet")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Create your first section to organize your routine skills.")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            Button("Add First Section") {
                addNewSection()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
    }
    
    // MARK: - Private Functions
    
    private func openSectionManagement(for sectionNumber: Int16, preselecting selection: Set<NSManagedObjectID>) {
        selectedSkillIDsForManagement = selection
        sectionForSkillManagement = sectionNumber
    }
    
    private func moveSections(from source: IndexSet, to destination: Int) {
        var updatedSections = sectionOrder
        
        for (index, sectionNumber) in updatedSections.enumerated() {
            skillService.updateSectionOrder(for: sectionNumber, to: Int16(index + 1), in: viewContext)
        }
        
        try? viewContext.save()
    }
    
    private func addNewSection() {
        let maxSection = sectionOrder.max() ?? 0
        let newSectionNumber = maxSection + 1
        
        // Create a placeholder skill for the new section
        let newSkill = Skill(context: viewContext)
        newSkill.name = "New Skill"
        newSkill.difficulty = "Level Appropriate"
        newSkill.sectionOrder = newSectionNumber
        newSkill.sectionName = "Section \(newSectionNumber)"
        newSkill.routine = routine
        
        try? viewContext.save()
    }
    
    private func moveSkills(_ selectedSkills: [Skill], to targetSection: Int16) {
        for skill in selectedSkills {
            skillService.updateSectionOrder(for: skill.sectionOrder, to: targetSection, in: viewContext)
        }
        try? viewContext.save()
    }
    
    private func createSection(with selectedSkills: [Skill], placement: SectionPlacement) {
        let newSectionNumber: Int16
        
        switch placement {
        case .beginning:
            newSectionNumber = 1
            // Shift existing sections down
            for sectionNumber in sectionOrder {
                skillService.updateSectionOrder(for: sectionNumber, to: sectionNumber + 1, in: viewContext)
            }
        case .after(let afterSection):
            newSectionNumber = afterSection + 1
            // Shift sections after the target down
            for sectionNumber in sectionOrder where sectionNumber > afterSection {
                skillService.updateSectionOrder(for: sectionNumber, to: sectionNumber + 1, in: viewContext)
            }
        case .end:
            newSectionNumber = (sectionOrder.max() ?? 0) + 1
        }
        
        // Move selected skills to new section
        for skill in selectedSkills {
            skillService.updateSectionOrder(for: skill.sectionOrder, to: newSectionNumber, in: viewContext)
        }
        
        try? viewContext.save()
    }
    
    private func deleteSection(_ sectionNumber: Int16) {
        let skillsInSection = groupedSkills[sectionNumber] ?? []
        
        // Delete all skills in the section
        for skill in skillsInSection {
            viewContext.delete(skill)
        }
        
        // Shift remaining sections up
        for sectionNum in sectionOrder where sectionNum > sectionNumber {
            skillService.updateSectionOrder(for: sectionNum, to: sectionNum - 1, in: viewContext)
        }
        
        try? viewContext.save()
        sectionToDelete = nil
    }
}
