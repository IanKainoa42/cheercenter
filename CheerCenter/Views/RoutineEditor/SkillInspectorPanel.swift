import SwiftUI
import CoreData

/// Right panel (iPad) or sheet (iPhone) showing skill editor and assignment functionality
struct SkillInspectorPanel: View {
    let mode: InspectorMode
    let selectedSkill: Skill?
    let selectedSkills: [Skill]
    let skillViewModel: SkillViewModel
    let onModeChanged: (InspectorMode) -> Void
    let onSkillUpdated: () -> Void
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @State private var showingAssignment = false
    @State private var showingFullEdit = false
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                switch mode {
                case .none:
                    emptyStateView
                case .edit:
                    if let skill = selectedSkill {
                        singleSkillEditView(skill: skill)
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
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
        .sheet(isPresented: $showingFullEdit) {
            if let skill = selectedSkill {
                EditSkillView(skill: skill)
                    .environmentObject(skillViewModel)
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
    
    private func singleSkillEditView(skill: Skill) -> some View {
        VStack(spacing: 0) {
            // Skill info header
            skillInfoHeader(skill: skill)
            
            Divider()
            
            // Action buttons
            actionButtonsView(skill: skill)
            
            Divider()
            
            // Simplified skill editor with inline quantity editing
            simplifiedSkillEditView(skill: skill)
        }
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
                
                Button(action: {
                    // This would show move to section picker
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
                
                Button(action: {
                    // This would show delete confirmation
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
            }
            .padding()
            
            Spacer()
        }
    }
    
    private func skillInfoHeader(skill: Skill) -> some View {
        VStack(spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(skill.name ?? "Unnamed Skill")
                        .font(.headline)
                        .fontWeight(.semibold)
                    
                    Text(skill.difficulty ?? "Unknown")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Assignment status indicator
                assignmentStatusIndicator(skill: skill)
            }
            
            // Skill details
            HStack(spacing: 16) {
                Label("Section \(skill.sectionOrder)", systemImage: "rectangle.stack")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                if skill.attemptCount > 1 {
                    Label("\(skill.attemptCount) attempts", systemImage: "repeat")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                if skill.isSequence {
                    Label("Sequence", systemImage: "arrow.right.arrow.left")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding()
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
    
    private func actionButtonsView(skill: Skill) -> some View {
        VStack(spacing: 12) {
            // Assignment button
            Button(action: {
                showingAssignment = true
            }) {
                HStack {
                    Image(systemName: skillViewModel.isStuntSkill(skill.name ?? "") || skillViewModel.isTossSkill(skill.name ?? "") ? "person.3.fill" : "person.fill")
                    Text(skillViewModel.isStuntSkill(skill.name ?? "") || skillViewModel.isTossSkill(skill.name ?? "") ? "Assign Stunt Groups" : "Assign Athletes")
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.accentColor)
                .foregroundColor(.white)
                .cornerRadius(12)
            }
            
            // Additional actions could go here
            HStack(spacing: 12) {
                Button(action: {
                    showingFullEdit = true
                }) {
                    HStack {
                        Image(systemName: "pencil.circle")
                        Text("Full Edit")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.green)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
                
                Button(action: {
                    // Move to different section
                }) {
                    HStack {
                        Image(systemName: "arrow.right.square")
                        Text("Move")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.orange)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
                
                Button(action: {
                    // Duplicate skill
                }) {
                    HStack {
                        Image(systemName: "doc.on.doc")
                        Text("Duplicate")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
            }
        }
        .padding()
    }
    
    private func simplifiedSkillEditView(skill: Skill) -> some View {
        ScrollView {
            VStack(spacing: 16) {
                // Inline quantity editor
                InlineQuantityEditor(skill: skill)
                    .environmentObject(skillViewModel)
                
                // Basic skill info (read-only)
                VStack(spacing: 12) {
                    HStack {
                        Text("Skill Details")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                    
                    VStack(spacing: 8) {
                        HStack {
                            Text("Name:")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            Spacer()
                            Text(skill.name ?? "Unknown")
                                .font(.subheadline)
                                .fontWeight(.medium)
                        }
                        
                        HStack {
                            Text("Difficulty:")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            Spacer()
                            Text(skill.difficulty ?? "Unknown")
                                .font(.subheadline)
                                .fontWeight(.medium)
                        }
                        
                        HStack {
                            Text("Section:")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            Spacer()
                            Text("Section \(skill.sectionOrder)")
                                .font(.subheadline)
                                .fontWeight(.medium)
                        }
                        
                        if skill.isSequence {
                            HStack {
                                Text("Type:")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text("Sequence")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                            }
                        }
                    }
                }
                .padding()
                .background(Color.gray.opacity(0.05))
                .cornerRadius(12)
                
                // Quick actions
                VStack(spacing: 12) {
                    HStack {
                        Text("Quick Actions")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                    
                    HStack(spacing: 12) {
                        Button(action: {
                            // Move to different section
                        }) {
                            HStack {
                                Image(systemName: "arrow.right.square")
                                Text("Move")
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.orange)
                            .foregroundColor(.white)
                            .cornerRadius(8)
                        }
                        
                        Button(action: {
                            // Duplicate skill
                        }) {
                            HStack {
                                Image(systemName: "doc.on.doc")
                                Text("Duplicate")
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(8)
                        }
                    }
                }
                .padding()
                .background(Color.gray.opacity(0.05))
                .cornerRadius(12)
            }
            .padding()
        }
    }
    
    private func assignmentView(for skill: Skill) -> some View {
        // This would show the appropriate assignment view based on skill type
        if skillViewModel.isStuntSkill(skill.name ?? "") || skillViewModel.isTossSkill(skill.name ?? "") {
            return AnyView(SkillAssignmentView(skill: skill)
                .environmentObject(skillViewModel)
                .environmentObject(StuntGroupViewModel()))
        } else {
            return AnyView(SkillAssignmentView(skill: skill)
                .environmentObject(skillViewModel)
                .environmentObject(StuntGroupViewModel()))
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
