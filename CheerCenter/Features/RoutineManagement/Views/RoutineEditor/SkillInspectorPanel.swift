import CoreData
import SwiftUI

/// Right panel (iPad) or sheet (iPhone) showing skill editor and assignment functionality
struct SkillInspectorPanel: View {
    let mode: InspectorMode
    let selectedSkill: Skill?
    let selectedSkills: [Skill]
    let skillViewModel: SkillViewModel
    let onModeChanged: (InspectorMode) -> Void
    let onSkillUpdated: () -> Void
    let onDismiss: () -> Void  // New callback to handle dismissal and state clearing
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @State private var showingAssignment = false
    @State private var showingDeleteConfirmation = false
    @State private var showingMoveSection = false
    @State private var sectionPickerSelection: String?
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                switch mode {
                case .none:
                    emptyStateView
                case .edit:
                    if let skill = selectedSkill {
                        EditSkillView(skill: skill, onDismiss: {
                            onDismiss()  // Use the callback to clear selection and dismiss
                        })
                            .environmentObject(skillViewModel)
                    } else {
                        emptyStateView
                    }
                case .bulk:
                    bulkSkillsView
                }
            }
            .navigationTitle(inspectorTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // Only show Done button when not in edit mode (EditSkillView has its own Done button)
                if mode != .edit {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button("Done") {
                            onDismiss()  // Use the callback to clear selection and dismiss
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $showingAssignment) {
            if let skill = selectedSkill {
                if skillViewModel.isStuntSkill(skill.name ?? "") || skillViewModel.isTossSkill(skill.name ?? "") {
                    // Show stunt group assignment
                    UnifiedStuntPositionView(skill: skill, attemptNumber: nil, athletes: [], onSave: { _ in
                        // Handle save
                    }, onCancel: { dismiss() })
                        .environmentObject(skillViewModel)
                        .environmentObject(stuntGroupViewModel)
                } else {
                    // Show individual athlete assignment
                    SkillAssignmentView(skill: skill)
                        .environmentObject(skillViewModel)
                        .environmentObject(stuntGroupViewModel)
                }
            }
        }
        .alert("Delete Skills", isPresented: $showingDeleteConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                deleteSelectedSkills()
            }
        } message: {
            if selectedSkills.count == 1 {
                Text("Are you sure you want to delete '\(selectedSkills.first?.name ?? "this skill")'? This action cannot be undone.")
            } else {
                Text("Are you sure you want to delete \(selectedSkills.count) skills? This action cannot be undone.")
            }
        }
    }
    
    private var inspectorTitle: String {
        switch mode {
        case .none:
            return "Inspector"
        case .edit:
            return "Edit Skill"
        case .bulk:
            return "Bulk Actions (\(selectedSkills.count))"
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "sidebar.right")
                .font(.system(size: 48))
                .foregroundColor(.secondary.opacity(0.7))
            
            Text("Inspector")
                .font(.headline)
                .foregroundColor(.secondary)
            
            Text("Select a skill to edit or assign")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var bulkSkillsView: some View {
        VStack(spacing: 16) {
            // Bulk actions header
            VStack(spacing: 8) {
                Text("Bulk Actions")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Text("\(selectedSkills.count) skills selected")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding()
            
            // Skills summary
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(selectedSkills, id: \.objectID) { skill in
                        SkillSummaryRow(skill: skill)
                            .environmentObject(skillViewModel)
                    }
                }
                .padding(.horizontal)
            }
            .frame(maxHeight: 200)
            
            Divider()
            
            // Bulk action buttons
            VStack(spacing: 12) {
                Button(action: {
                    showingAssignment = true
                }) {
                    HStack {
                        Image(systemName: "person.3.fill")
                        Text("Assign Athletes")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.accentColor)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
                .accessibilityLabel("Assign Athletes to Selected Skills")
                
                Button(action: {
                    showingMoveSection = true
                }) {
                    HStack {
                        Image(systemName: "arrow.right.square")
                        Text("Move to Section")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.orange)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
                .accessibilityLabel("Move Skills to Different Section")
                .sheet(isPresented: $showingMoveSection) {
                    MoveSectionSheet(
                        currentRoutine: selectedSkill?.routine, // if nil will fallback to first selectedSkill's routine
                        excludedSections: Array(Set(selectedSkills.compactMap { $0.sectionName })),
                        onSectionChosen: { targetSection in
                            moveSelectedSkills(toSection: targetSection)
                            showingMoveSection = false
                        },
                        onCancel: { showingMoveSection = false }
                    )
                }
                
                Button(action: {
                    showingDeleteConfirmation = true
                }) {
                    HStack {
                        Image(systemName: "trash")
                        Text("Delete Skills")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.red)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
                .accessibilityLabel("Delete Selected Skills")
            }
            .padding()
            
            Spacer()
        }
    }
    
    private func assignmentStatusIndicator(skill: Skill) -> some View {
        let isAssigned = !(skill.athletes?.allObjects.isEmpty ?? true) || !(skill.stuntGroups?.allObjects.isEmpty ?? true)
        
        return HStack(spacing: 4) {
            Image(systemName: isAssigned ? "checkmark.circle.fill" : "exclamationmark.circle")
                .foregroundColor(isAssigned ? .green : .orange)
            
            Text(isAssigned ? "Assigned" : "Unassigned")
                .font(.caption)
                .foregroundColor(isAssigned ? .green : .orange)
        }
    }
    
    private func deleteSelectedSkills() {
        // Delete all selected skills
        for skill in selectedSkills {
            skillViewModel.deleteSkill(skill, context: viewContext)
        }
        
        // Save the context
        do {
            try viewContext.save()
            onSkillUpdated() // Notify parent that skills were updated
            onDismiss() // Close the inspector
        } catch {
            print("Error deleting skills: \(error)")
        }
    }
    
    private func moveSelectedSkills(toSection targetSection: String) {
        guard !selectedSkills.isEmpty, let skill = selectedSkills.first, skill.routine != nil else { return }
        let skillService = SkillManagementService(context: viewContext)
        for skill in selectedSkills {
            skillService.moveSkill(skill, toSection: targetSection)
        }
        do {
            try viewContext.save()
            onSkillUpdated()
        } catch {
            print("Failed to move skills: \(error)")
        }
    }
}

// MARK: - Skill Summary Row

private struct SkillSummaryRow: View {
    let skill: Skill
    @EnvironmentObject var skillViewModel: SkillViewModel
    
    private var isAssigned: Bool {
        if skillViewModel.isStuntSkill(skill.name ?? "") || skillViewModel.isTossSkill(skill.name ?? "") {
            return !(skill.stuntGroups?.allObjects.isEmpty ?? true)
        } else {
            return !(skill.athletes?.allObjects.isEmpty ?? true)
        }
    }
    
    var body: some View {
        HStack(spacing: 12) {
            // Skill icon
            Image(systemName: isAssigned ? "person.circle.fill" : "person.circle")
                .font(.title3)
                .foregroundColor(isAssigned ? .green : .gray)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(skill.name ?? "Unnamed Skill")
                    .font(.headline)
                    .lineLimit(1)
                
                HStack(spacing: 8) {
                    Text(skill.difficulty ?? "Unknown")
                        .font(.caption)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(difficultyColor(skill.difficulty ?? ""))
                        .foregroundColor(.white)
                        .cornerRadius(4)
                    
                    Text("Section \(skill.sectionOrder)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            // Assignment status
            Image(systemName: isAssigned ? "checkmark.circle.fill" : "exclamationmark.circle")
                .foregroundColor(isAssigned ? .green : .orange)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.secondary.opacity(0.1))
        )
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

// MoveSectionSheet implementation (at bottom of file):
private struct MoveSectionSheet: View {
    let currentRoutine: Routine?
    let excludedSections: [String]
    let onSectionChosen: (String) -> Void
    let onCancel: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var selectedSection: String = ""
    @State private var sections: [String] = []
    
    var body: some View {
        NavigationView {
            VStack {
                VStack(spacing: 16) {
                    Text("Choose target section")
                        .font(.headline)
                        .padding(.top)
                    
                    Picker("Section", selection: $selectedSection) {
                        ForEach(sections, id: \.self) { section in
                            Text(section).tag(section)
                        }
                    }
                    .pickerStyle(.wheel)
                    .padding()
                }
                
                Spacer()
            }
            .navigationTitle("Move to Section")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Move") {
                        guard !selectedSection.isEmpty else { return }
                        onSectionChosen(selectedSection)
                        dismiss()
                    }.disabled(selectedSection.isEmpty)
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        onCancel()
                        dismiss()
                    }
                }
            }
        }
        .onAppear {
            if let routine = currentRoutine {
                let skillService = SkillManagementService()
                let allSections = skillService.getSectionNames(for: routine)
                self.sections = allSections.filter { !excludedSections.contains($0) }
                self.selectedSection = self.sections.first ?? ""
            }
        }
    }
}
