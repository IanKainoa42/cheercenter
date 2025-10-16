import SwiftUI
import CoreData

// MARK: - Section Skill Management Sheet

struct SectionSkillManagementSheet: View {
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
    
    private var moveTargets: [Int16] {
        allSections.filter { $0 != sectionNumber }.sorted()
    }
    
    private var selectedSkills: [Skill] {
        skills.filter { selectedSkillIDs.contains($0.objectID) }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                // Skills selection
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Select Skills")
                            .font(.headline)
                        Spacer()
                        Button(selectedSkillIDs.count == skills.count ? "Deselect All" : "Select All") {
                            toggleSelectAll()
                        }
                        .font(.caption)
                    }
                    
                    SkillSegmentGrid(
                        skills: skills,
                        selectedSkillIDs: selectedSkillIDs,
                        onSelectSkill: { skill in
                            toggleSelection(for: skill)
                        }
                    )
                }
                
                if !selectedSkills.isEmpty {
                    Divider()
                    
                    // Move to existing section
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Move to Section")
                            .font(.headline)
                        
                        HStack {
                            Picker("Target Section", selection: $afterTarget) {
                                ForEach(moveTargets, id: \.self) { section in
                                    Text("Section \(section)").tag(section)
                                }
                            }
                            .pickerStyle(.menu)
                            
                            Button("Move") {
                                handleMove(to: afterTarget)
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(selectedSkills.isEmpty)
                        }
                    }
                    
                    Divider()
                    
                    // Create new section
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Create New Section")
                            .font(.headline)
                        
                        VStack(spacing: 8) {
                            Picker("Placement", selection: $placementChoice) {
                                ForEach(PlacementChoice.allCases) { choice in
                                    Text(choice.rawValue).tag(choice)
                                }
                            }
                            .pickerStyle(.segmented)
                            
                            if placementChoice == .after {
                                Picker("After Section", selection: $afterTarget) {
                                    ForEach(allSections.sorted(), id: \.self) { section in
                                        Text("Section \(section)").tag(section)
                                    }
                                }
                                .pickerStyle(.menu)
                            }
                            
                            Button("Create Section") {
                                handleCreateSection()
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(selectedSkills.isEmpty)
                        }
                    }
                }
                
                Spacer()
            }
            .padding()
            .navigationTitle("Manage Section \(sectionNumber)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private func toggleSelection(for skill: Skill) {
        if selectedSkillIDs.contains(skill.objectID) {
            selectedSkillIDs.remove(skill.objectID)
        } else {
            selectedSkillIDs.insert(skill.objectID)
        }
    }
    
    private func toggleSelectAll() {
        if selectedSkillIDs.count == skills.count {
            selectedSkillIDs.removeAll()
        } else {
            selectedSkillIDs = Set(skills.map { $0.objectID })
        }
    }
    
    private func handleMove(to target: Int16) {
        onMoveToSection(selectedSkills, target)
        dismiss()
    }
    
    private func handleCreateSection() {
        let placement: SectionPlacement
        switch placementChoice {
        case .beginning:
            placement = .beginning
        case .after:
            placement = .after(afterTarget)
        case .end:
            placement = .end
        }
        
        onCreateSection(selectedSkills, placement)
        dismiss()
    }
}
