import SwiftUI
import CoreData

struct EditSkillView: View {
    let skill: Skill
    let onDismiss: (() -> Void)?
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.dismiss) private var environmentDismiss
    @Environment(\.managedObjectContext) private var viewContext
    
    @State private var showingDeleteConfirmation = false
    @State private var showingSkillSelection = false
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Skill info header
                skillInfoHeader(skill: skill)
                
                // Inline quantity editor
                InlineQuantityEditor(skill: skill)
                    .environmentObject(skillViewModel)
                
                // Basic skill info (read-only)
                skillDetailsSection(skill: skill)
                
                // Action buttons
                actionButtonsSection(skill: skill)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .sheet(isPresented: $showingSkillSelection) {
            SkillReplacementView(skill: skill)
                .environmentObject(skillViewModel)
        }
        .alert("Delete Skill", isPresented: $showingDeleteConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                deleteSkill()
            }
        } message: {
            Text("Are you sure you want to delete this skill? This action cannot be undone.")
        }
    }
    
    private func skillInfoHeader(skill: Skill) -> some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(skill.name ?? "Unknown Skill")
                        .font(.title2)
                        .fontWeight(.semibold)
                    
                    Text(skill.difficulty ?? "Unknown Difficulty")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                assignmentStatusIndicator(skill: skill)
            }
            
            if skill.isSequence {
                HStack {
                    Image(systemName: "list.number")
                        .foregroundColor(.blue)
                    Text("Sequence Skill")
                        .font(.caption)
                        .foregroundColor(.blue)
                    Spacer()
                }
            }
        }
        .padding()
        .background(Color.gray.opacity(0.05))
        .cornerRadius(12)
    }
    
    private func skillDetailsSection(skill: Skill) -> some View {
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
    }
    
    private func actionButtonsSection(skill: Skill) -> some View {
        VStack(spacing: 12) {
            HStack {
                Text("Quick Actions")
                    .font(.headline)
                    .foregroundColor(.secondary)
                Spacer()
            }
            
            VStack(spacing: 12) {
                // Assignment button
                Button(action: {
                    // Handle assignment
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
                
                // Done button
                Button(action: {
                    if let onDismiss = onDismiss {
                        onDismiss()
                    } else {
                        environmentDismiss()
                    }
                }) {
                    HStack {
                        Image(systemName: "checkmark")
                        Text("Done")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.green)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
                
                // Additional action buttons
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
    
    private func deleteSkill() {
        skillViewModel.deleteSkill(skill, context: skillViewModel.coreDataService.context)
        if let onDismiss = onDismiss {
            onDismiss()
        } else {
            environmentDismiss()
        }
    }
}

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let skill = Skill(context: context)
    skill.id = UUID()
    skill.name = "Back Handspring"
    skill.difficulty = "Level Appropriate"
    skill.sectionOrder = 1
    
    return EditSkillView(skill: skill, onDismiss: nil)
        .environmentObject(SkillViewModel())
}