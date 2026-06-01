import CoreData
import SwiftUI

/// View for creating a sequence from selected skills
struct CreateSequenceFromSkillsView: View {
    let routine: Routine
    let selectedSkills: [Skill]
    let sectionName: String
    let sectionOrder: Int16
    
    let onSequenceCreated: () -> Void
    let onCancel: () -> Void
    
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    
    @State private var sequenceName = ""
    @State private var errorMessage: String?
    @State private var isCreating = false
    
    var body: some View {
        NavigationStack {
            Form {
                SwiftUI.Section(header: Text("Sequence Details"), footer: Text("Enter a name for your stunt sequence")) {
                    TextField("Sequence Name", text: $sequenceName)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled(true)
                        .submitLabel(.done)
                        .onSubmit {
                            if !sequenceName.isEmpty {
                                createSequence()
                            }
                        }
                }
                
                SwiftUI.Section(header: Text("Skills in Sequence")) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Selected Skills (\(selectedSkills.count))")
                            .font(.headline)
                        
                        ForEach(selectedSkills, id: \.objectID) { skill in
                            HStack {
                                Image(systemName: skillViewModel.isStuntOrTossSkill(skill) ? "star.fill" : "circle.fill")
                                    .foregroundColor(.accentColor)
                                    .font(.caption)
                                
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(skill.name ?? "Unnamed Skill")
                                        .font(.subheadline)
                                    Text(skill.difficulty ?? "Unknown")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                
                                Spacer()
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    .padding(.vertical, 8)
                }
                
                if let errorMessage = errorMessage {
                    SwiftUI.Section(header: Text("Error")) {
                        Text(errorMessage)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
            }
            .navigationTitle("Create Sequence")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        onCancel()
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        createSequence()
                    }
                    .fontWeight(.bold)
                    .disabled(sequenceName.isEmpty || isCreating)
                }
            }
            .interactiveDismissDisabled(isCreating || !sequenceName.isEmpty)
        }
    }
    
    private func createSequence() {
        guard !sequenceName.isEmpty else {
            errorMessage = "Please enter a sequence name"
            return
        }
        
        guard selectedSkills.count >= 2 else {
            errorMessage = "At least 2 skills are required to create a sequence"
            return
        }
        
        // Validate all skills are still valid
        let validSkills = selectedSkills.filter { skill in
            !skill.isSequence && skill.parentSequence == nil && skillViewModel.isStuntOrTossSkill(skill)
        }
        
        guard validSkills.count == selectedSkills.count else {
            errorMessage = "One or more selected skills are invalid for sequences"
            return
        }
        
        // Check all are in the same section
        let firstSectionName = validSkills.first?.sectionName
        guard validSkills.allSatisfy({ $0.sectionName == firstSectionName }) else {
            errorMessage = "All skills must be in the same section"
            return
        }
        
        isCreating = true
        errorMessage = nil
        
        // Create the sequence
        let sequence = Skill(context: viewContext)
        sequence.id = UUID()
        sequence.name = sequenceName
        sequence.sectionName = sectionName
        sequence.sectionOrder = sectionOrder
        sequence.isSequence = true
        sequence.routine = routine
        
        // Link to section if it exists
        if let sections = routine.sections as? Set<Section>,
           let section = sections.first(where: { $0.name == sectionName }) {
            sequence.section = section
        }
        
        // Determine the order for the sequence (should be before its children)
        // Use the minimum sectionOrder of selected skills, or place at the beginning
        // Optimization: Using .lazy avoids allocating an intermediate array before calculating the min
        let minOrder = validSkills.lazy.map { $0.sectionOrder }.min() ?? sectionOrder
        sequence.sectionOrder = minOrder
        
        // Link selected skills as children of the sequence
        // Update their order to be sequential within the sequence
        for (index, skill) in validSkills.enumerated() {
            skill.parentSequence = sequence
            skill.sectionOrder = minOrder + Int16(index + 1) // Children come after sequence
        }
        
        // Save
        do {
            try viewContext.save()
            // Post notification to trigger UI refresh
            NotificationCenter.default.post(name: .skillAssignmentChanged, object: nil)
            onSequenceCreated()
            dismiss()
        } catch {
            errorMessage = "Failed to create sequence: \(error.localizedDescription)"
            isCreating = false
        }
    }
}

// MARK: - Preview

#if DEBUG
#Preview {
    @MainActor
    func makePreview() -> some View {
        let controller = PersistenceController(inMemory: true)
        let context = controller.container.viewContext
        
        let team = Team(context: context)
        team.id = UUID()
        team.name = "Preview Team"
        team.level = 1
        team.createdDate = Date()
        
        let routine = Routine(context: context)
        routine.id = UUID()
        routine.createdDate = Date()
        routine.team = team
        
        let skill1 = Skill(context: context)
        skill1.id = UUID()
        skill1.name = "Switch Up"
        skill1.sectionName = "Stunts"
        skill1.sectionOrder = 1
        skill1.routine = routine
        
        let skill2 = Skill(context: context)
        skill2.id = UUID()
        skill2.name = "Full Up"
        skill2.sectionName = "Stunts"
        skill2.sectionOrder = 2
        skill2.routine = routine
        
        let skill3 = Skill(context: context)
        skill3.id = UUID()
        skill3.name = "High-to-High"
        skill3.sectionName = "Stunts"
        skill3.sectionOrder = 3
        skill3.routine = routine
        
        _ = try? context.save()
        
        let selectedSkills = [skill1, skill2, skill3]
        
        return CreateSequenceFromSkillsView(
            routine: routine,
            selectedSkills: selectedSkills,
            sectionName: "Stunts",
            sectionOrder: 1,
            onSequenceCreated: {
                AppLogger.ui("Sequence created", level: .debug)
            },
            onCancel: {
                AppLogger.ui("Cancelled", level: .debug)
            }
        )
        .environment(\.managedObjectContext, context)
        .environmentObject(SkillViewModel(coreDataService: BaseCoreDataService(context: context)))
    }
    return makePreview()
}
#endif
