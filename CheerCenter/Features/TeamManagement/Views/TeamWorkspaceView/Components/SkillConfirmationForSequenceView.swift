import CoreData
import SwiftUI

/// Confirmation view specifically for adding skills to sequences
struct SkillConfirmationForSequenceView: View {
    let skill: OfficialSkill
    let routine: Routine
    let sequence: Skill
    let sectionName: String
    let selectedCategory: SkillCategory?
    let onSkillAdded: () -> Void

    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text("Confirm Skill Addition")
                    .font(.title2)
                    .fontWeight(.semibold)

                VStack(alignment: .leading, spacing: 12) {
                    Text("Skill: \(skill.name)")
                        .font(.headline)

                    Text("Difficulty: \(skill.difficulty)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)

                    Text("Category: \(skill.category)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)

                    Text("Will be added to sequence: \(sequence.name ?? "Unknown")")
                        .font(.subheadline)
                        .foregroundColor(AppConfiguration.Colors.primary)
                        .fontWeight(.medium)
                }
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(AppConfiguration.UI.mediumCornerRadius)

                Button(action: {
                    // Create skill and link it to the sequence as a child
                    let skillService = SkillManagementService(context: viewContext)
                    let categoryName = selectedCategory?.name ?? skill.category

                    // Get the next order for skills in this sequence
                    let existingChildSkills = (sequence.childSkills as? Set<Skill> ?? [])
                    let nextOrder = Int16(existingChildSkills.count + 1)

                    // Create the skill
                    if skill.isSequence, let sequenceSkills = skill.sequenceSkills {
                        // If it's a sequence skill, still create it as a regular skill within the parent sequence
                        let newSkill = skillService.addSkill(
                            to: routine,
                            name: skill.name,
                            difficulty: skill.difficulty,
                            sectionName: sectionName,
                            sectionNumber: nextOrder,
                            isSequence: false,  // Child skills are not sequences
                            sequenceSkills: sequenceSkills,
                            categoryName: categoryName
                        )
                        // Link to parent sequence
                        newSkill?.parentSequence = sequence
                    } else {
                        let newSkill = skillService.addSkill(
                            to: routine,
                            name: skill.name,
                            difficulty: skill.difficulty,
                            sectionName: sectionName,
                            sectionNumber: nextOrder,
                            categoryName: categoryName
                        )
                        // Link to parent sequence
                        newSkill?.parentSequence = sequence
                        newSkill?.isSequence = false  // Ensure it's not a sequence itself
                    }

                    // Link to section if it exists
                    // The skill service should handle this, but ensure it's set
                    if let sections = routine.sections?.allObjects as? [Section],
                        sections.first(where: { $0.name == sectionName }) != nil {
                        // Section exists and will be linked by the skill service
                    }

                    do {
                        try viewContext.save()
                        AppLogger.coreData(
                            "Successfully added skill to sequence: \(sequence.name ?? "Unknown")",
                            level: .info)
                    } catch {
                        AppLogger.coreData(
                            "Failed to save skill to sequence: \(error.localizedDescription)",
                            level: .error)
                    }

                    // Post notification to trigger UI refresh
                    NotificationCenter.default.post(
                        name: .skillAssignmentChanged,
                        object: nil
                    )

                    onSkillAdded()
                }) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text("Add Skill to Sequence")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.green)
                    .foregroundColor(.white)
                    .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
                    .font(.headline)
                    .fontWeight(.semibold)
                }
                .padding(.horizontal)

                Spacer()
            }
            .padding()
            .navigationTitle("Confirm")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .interactiveDismissDisabled()
        }
    }
}
