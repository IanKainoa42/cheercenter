import SwiftUI
import CoreData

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
    @Environment(\.managedObjectContext) private var viewContext
    
    @State private var showingMoveMenu = false
    @State private var targetSectionForMove: Int16?
    @State private var showingAddSkill = false
    @State private var showingBulkAdd = false
    
    private var sectionOrder: [Int16] {
        // Get all section orders from the routine
        let allSkills = routine.skills?.allObjects as? [Skill] ?? []
        return Set(allSkills.map { $0.sectionOrder }).sorted()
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
        .navigationTitle(selectedSection != nil ? "Section \(selectedSection!)" : "Skills")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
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
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
            
            if !selectedSkills.isEmpty {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Clear (\(selectedSkills.count))") {
                        selectedSkills.removeAll()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button("Assign Athletes") {
                            onBulkAction(.assign)
                        }
                        
                        Menu("Move to Section") {
                            ForEach(sectionOrder, id: \.self) { sectionNumber in
                                if sectionNumber != selectedSection {
                                    Button("Section \(sectionNumber)") {
                                        onBulkAction(.move(sectionNumber))
                                    }
                                }
                            }
                        }
                        
                        Divider()
                        
                        Button("Delete Skills", role: .destructive) {
                            onBulkAction(.delete)
                        }
                    } label: {
                        Text("Actions")
                            .fontWeight(.semibold)
                    }
                }
            }
        }
        .sheet(isPresented: $showingAddSkill) {
            if let section = selectedSection {
                AddSkillView(routine: routine, sectionName: "Section \(section)")
                    .environmentObject(skillViewModel)
            }
        }
        .sheet(isPresented: $showingBulkAdd) {
            if let section = selectedSection {
                BulkAddSkillsView(routine: routine, sectionName: "Section \(section)")
                    .environmentObject(skillViewModel)
            }
        }
    }
    
    private var headerView: some View {
        VStack(spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(selectedSection != nil ? "Section \(selectedSection!)" : "All Skills")
                        .font(.headline)
                        .fontWeight(.semibold)
                    
                    Text("\(skills.count) skills")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Multi-select toggle
                Button(action: {
                    isMultiSelectMode.toggle()
                    if !isMultiSelectMode {
                        selectedSkills.removeAll()
                    }
                }) {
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
        VStack(spacing: 16) {
            Image(systemName: "star.circle")
                .font(.system(size: 48))
                .foregroundColor(.secondary.opacity(0.7))
            
            Text("No Skills")
                .font(.headline)
                .foregroundColor(.secondary)
            
            Text("Add skills to this section")
                .font(.caption)
                .foregroundColor(.secondary)
            
            Button("Add First Skill") {
                // This would trigger add skill sheet
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var skillsListView: some View {
        List {
            ForEach(skills, id: \.objectID) { skill in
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

// MARK: - Skill Row View

private struct UnifiedSkillRowView: View {
    let skill: Skill
    let isSelected: Bool
    let isMultiSelectMode: Bool
    let onTap: () -> Void
    let onToggleSelection: () -> Void
    
    @EnvironmentObject var skillViewModel: SkillViewModel
    
    private var isAssigned: Bool {
        // Check if this is a stunt/toss skill (uses stunt group assignment)
        if skillViewModel.isStuntSkill(skill.name ?? "") || skillViewModel.isTossSkill(skill.name ?? "") {
            // For multi-attempt skills, check if all attempts are assigned
            if skill.attemptCount > 1 {
                return skillViewModel.getAssignedAttemptsCount(skill) == skill.attemptCount
            } else {
                return !(skill.stuntGroups?.allObjects.isEmpty ?? true)
            }
        } else {
            // For individual skills (tumbling, jumps), check athlete assignments
            return !(skill.athletes?.allObjects.isEmpty ?? true)
        }
    }
    
    private var skillInstanceCount: Int {
        // Check if this is a stunt/toss skill (uses stunt group assignment)
        if skillViewModel.isStuntSkill(skill.name ?? "") || skillViewModel.isTossSkill(skill.name ?? "") {
            // For multi-attempt skills, count stunt group instances across all attempts
            if skill.attemptCount > 1 {
                let attempts = skillViewModel.getSkillAttempts(skill)
                return attempts.compactMap { attempt in
                    return attempt.stuntGroup != nil ? 1 : 0
                }.reduce(0, +)
            } else {
                // For stunt groups: 1 stunt group = 1 skill instance (regardless of group size)
                if let stuntGroups = skill.stuntGroups as? Set<StuntGroup> {
                    return stuntGroups.count
                }
                return 0
            }
        } else {
            // For individual skills (tumbling, jumps): 1 athlete = 1 skill instance
            return skill.athletes?.count ?? 0
        }
    }
    
    var body: some View {
        HStack(spacing: 12) {
            // Selection indicator for multi-select mode
            if isMultiSelectMode {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundColor(isSelected ? .accentColor : .gray)
                    .onTapGesture {
                        onToggleSelection()
                    }
            }
            
            // Skill icon based on assignment status
            Image(systemName: isAssigned ? "person.circle.fill" : "person.circle")
                .font(.title2)
                .foregroundColor(isAssigned ? .green : .gray)
            
            VStack(alignment: .leading, spacing: 6) {
                Text(skill.name ?? "Unnamed Skill")
                    .font(.headline)
                    .foregroundColor(.primary)
                
                HStack(spacing: 8) {
                    // Difficulty badge
                    Text(skill.difficulty ?? "Unknown")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(difficultyColor(skill.difficulty ?? ""))
                        .cornerRadius(6)
                    
                    // Assignment status
                    HStack(spacing: 4) {
                        Image(systemName: isAssigned ? "checkmark.circle.fill" : "exclamationmark.circle")
                            .font(.caption2)
                            .foregroundColor(isAssigned ? .green : .orange)
                        
                        Text(assignmentText)
                            .font(.caption)
                            .foregroundColor(isAssigned ? .green : .orange)
                    }
                }
            }
            
            Spacer()
            
            // Action buttons (only show in single-select mode)
            if !isMultiSelectMode {
                HStack(spacing: 8) {
                    // Show assignment button for stunt/toss skills
                    if skillViewModel.isStuntSkill(skill.name ?? "") || skillViewModel.isTossSkill(skill.name ?? "") {
                        Button(action: {
                            // This would trigger assignment flow
                        }) {
                            HStack(spacing: 4) {
                                Image(systemName: "person.3.fill")
                                    .font(.caption)
                                Text("Groups")
                                    .font(.caption)
                                    .fontWeight(.medium)
                            }
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .foregroundColor(.blue)
                    }
                    
                    Button(action: onTap) {
                        Image(systemName: "pencil")
                            .font(.caption)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 4)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(isSelected ? Color.accentColor.opacity(0.1) : Color.clear)
        )
        .contentShape(Rectangle())
        .onTapGesture {
            if isMultiSelectMode {
                onToggleSelection()
            } else {
                onTap()
            }
        }
    }
    
    private var assignmentText: String {
        // Check if this is a stunt/toss skill (uses stunt group assignment)
        if skillViewModel.isStuntSkill(skill.name ?? "") || skillViewModel.isTossSkill(skill.name ?? "") {
            // For multi-attempt skills, show attempt assignment status
            if skill.attemptCount > 1 {
                let assignedAttempts = skillViewModel.getAssignedAttemptsCount(skill)
                if assignedAttempts == 0 {
                    return "\(skill.attemptCount) attempts - none assigned"
                } else if assignedAttempts == skill.attemptCount {
                    return "\(skill.attemptCount) attempts - all assigned"
                } else {
                    return "\(skill.attemptCount) attempts - \(assignedAttempts) assigned"
                }
            } else {
                // Single attempt stunt skill
                if let stuntGroups = skill.stuntGroups as? Set<StuntGroup>, !stuntGroups.isEmpty {
                    let groupNames = stuntGroups.compactMap { $0.name }.joined(separator: ", ")
                    let totalMembers = stuntGroups.reduce(0) { total, group in
                        var memberCount = 0
                        if group.flyer != nil { memberCount += 1 }
                        if group.spotter != nil { memberCount += 1 }
                        if group.mainBase != nil { memberCount += 1 }
                        if group.sideBase != nil { memberCount += 1 }
                        if group.frontSpot != nil { memberCount += 1 }
                        return total + memberCount
                    }
                    if totalMembers == 0 {
                        return "\(groupNames) (no members)"
                    } else if totalMembers == 1 {
                        return "\(groupNames) (1 member)"
                    } else {
                        return "\(groupNames) (\(totalMembers) members)"
                    }
                } else {
                    return "No stunt groups assigned"
                }
            }
        } else {
            // For individual skills (tumbling, jumps)
            if skillInstanceCount == 0 {
                return "Unassigned"
            } else if skillInstanceCount == 1 {
                return "1 athlete"
            } else {
                return "\(skillInstanceCount) athletes"
            }
        }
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
