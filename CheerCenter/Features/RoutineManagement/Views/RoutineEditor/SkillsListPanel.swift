import CoreData
import SwiftUI

/// Middle panel showing skills for selected section with multi-select and drag-to-move functionality
struct SkillsListPanel: View {
    let routine: Routine
    let selectedSection: Int16?
    let skills: [Skill]
    @Binding var selectedSkills: Set<NSManagedObjectID>
    @Binding var isMultiSelectMode: Bool
    let onSkillSelected: (Skill) -> Void
    let onBulkAction: (BulkAction) -> Void
    
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.managedObjectContext)
    private var viewContext
    
    @State private var showingMoveMenu = false
    @State private var targetSectionForMove: Int16?
    @State private var showingAddSkill = false
    @State private var showingBulkAdd = false
    
    // Memoized section order to prevent redundant calculations
    private let sectionOrder: [Int16]
    
    private var navigationTitleText: String {
        selectedSection.map { "Section \($0)" } ?? "Skills"
    }
    
    private var headerTitleText: String {
        selectedSection.map { "Section \($0)" } ?? "All Skills"
    }
    
    init(routine: Routine, selectedSection: Int16?, skills: [Skill], selectedSkills: Binding<Set<NSManagedObjectID>>, isMultiSelectMode: Binding<Bool>, onSkillSelected: @escaping (Skill) -> Void, onBulkAction: @escaping (BulkAction) -> Void) {
        self.routine = routine
        self.selectedSection = selectedSection
        self.skills = skills
        self._selectedSkills = selectedSkills
        self._isMultiSelectMode = isMultiSelectMode
        self.onSkillSelected = onSkillSelected
        self.onBulkAction = onBulkAction
        
        // Calculate section order once during initialization
        let allSkills = routine.skills?.allObjects as? [Skill] ?? []
        self.sectionOrder = Set(allSkills.map { $0.sectionOrder }).sorted()
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header with section info and actions
            headerView
            
            Divider()
            
            // Skills list
            if skills.isEmpty {
                emptyStateView
            } else {
                skillsListView
            }
        }
        .navigationTitle(navigationTitleText)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // Primary actions - always visible
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu(
                    content: {
                        Button("Add Skill") {
                            showingAddSkill = true
                        }
                        Button("Bulk Add Skills") {
                            showingBulkAdd = true
                        }
                        Divider()
                        Button(isMultiSelectMode ? "Exit Multi-Select" : "Multi-Select") {
                            isMultiSelectMode.toggle()
                            if !isMultiSelectMode {
                                selectedSkills.removeAll()
                            }
                        }
                    },
                    label: {
                        Image(systemName: "ellipsis.circle")
                            .accessibilityLabel("Section Actions")
                    }
                )
            }
            
            // Selection management
            if !selectedSkills.isEmpty {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Clear (\(selectedSkills.count))") {
                        selectedSkills.removeAll()
                    }
                    .accessibilityLabel("Clear Selection")
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu(
                        content: {
                            Button("Assign Athletes") {
                                onBulkAction(BulkAction.assign)
                            }
                            .accessibilityLabel("Assign Athletes to Selected Skills")
                            
                            Menu("Move to Section") {
                                ForEach(sectionOrder, id: \.self) { sectionNumber in
                                    if sectionNumber != selectedSection {
                                        Button("Section \(sectionNumber)") {
                                            onBulkAction(.move(sectionNumber))
                                        }
                                    }
                                }
                            }
                            .accessibilityLabel("Move Skills to Different Section")
                            
                            Divider()
                            
                            Button("Delete Skills", role: .destructive) {
                                onBulkAction(.delete)
                            }
                            .accessibilityLabel("Delete Selected Skills")
                        },
                        label: {
                            Text("Actions")
                                .fontWeight(.semibold)
                        }
                    )
                }
            }
        }
        .sheet(isPresented: $showingAddSkill) {
            if let section = selectedSection {
                AddSkillView(routine: routine, sectionName: "Section \(section)", sectionNumber: section)
                    .environmentObject(skillViewModel)
            }
        }
        .sheet(isPresented: $showingBulkAdd) {
            if let section = selectedSection {
                BulkAddSkillsView(routine: routine, sectionName: "Section \(section)", sectionNumber: section)
                    .environmentObject(skillViewModel)
            }
        }
    }
    
    private var headerView: some View {
        VStack(spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(headerTitleText)
                        .font(.headline)
                        .fontWeight(.semibold)
                    
                    Text("\(skills.count) skills")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Multi-select toggle
                Button(
                    action: {
                        isMultiSelectMode.toggle()
                        if !isMultiSelectMode {
                            selectedSkills.removeAll()
                        }
                    },
                    label: {
                        HStack(spacing: 4) {
                            Image(systemName: isMultiSelectMode ? "checkmark.circle.fill" : "circle")
                            Text(isMultiSelectMode ? "Multi-Select" : "Select")
                        }
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(isMultiSelectMode ? Color.accentColor.opacity(0.1) : Color.secondary.opacity(0.1))
                        )
                        .foregroundColor(isMultiSelectMode ? .accentColor : .secondary)
                    }
                )
                .buttonStyle(.plain)
            }
            
            // Selection summary
            if !selectedSkills.isEmpty {
                HStack {
                    Text("\(selectedSkills.count) selected")
                        .font(.caption)
                        .foregroundColor(.accentColor)
                    
                    Spacer()
                    
                    Button("Select All") {
                        selectedSkills = Set(skills.map { $0.objectID })
                    }
                    .font(.caption)
                    .foregroundColor(.accentColor)
                }
            }
        }
        .padding()
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "star.circle")
                .font(.system(size: 64))
                .foregroundColor(.secondary.opacity(0.7))
            
            VStack(spacing: 8) {
                Text("No Skills Yet")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                
                Text("Add skills to build this section")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            
            VStack(spacing: 12) {
                Button("Add First Skill") {
                    showingAddSkill = true
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.regular)
                .accessibilityLabel("Add First Skill to Section")
                
                Button("Bulk Add Skills") {
                    showingBulkAdd = true
                }
                .buttonStyle(.bordered)
                .controlSize(.regular)
                .accessibilityLabel("Bulk Add Multiple Skills")
            }
        }
        .padding(.vertical, 48)
        .padding(.horizontal, 32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var skillsListView: some View {
        List {
            ForEach(skills, id: \Skill.objectID) { skill in
                UnifiedSkillRowView(
                    skill: skill,
                    isSelected: selectedSkills.contains(skill.objectID),
                    isMultiSelectMode: isMultiSelectMode,
                    onTap: {
                        onSkillSelected(skill)
                    },
                    onToggleSelection: {
                        toggleSkillSelection(skill)
                    }
                )
                .environmentObject(skillViewModel)
            }
            .onMove(perform: moveSkills)
        }
        .listStyle(.insetGrouped)
    }
    
    private func toggleSkillSelection(_ skill: Skill) {
        if selectedSkills.contains(skill.objectID) {
            selectedSkills.remove(skill.objectID)
        } else {
            selectedSkills.insert(skill.objectID)
        }
    }
    
    private func moveSkills(from source: IndexSet, to destination: Int) {
        // This would handle reordering skills within the section
        // For now, we'll implement basic reordering
        var updatedSkills = skills
        updatedSkills.move(fromOffsets: source, toOffset: destination)
        
        // Update the order in Core Data if needed
        // This is a simplified implementation
    }
}
