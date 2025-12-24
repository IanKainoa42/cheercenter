import CoreData
import SwiftUI

// MARK: - Sequence Matrix View

/// Displays a matrix view for a stunt sequence, showing assignment of stunt groups to skills.
///
/// **LIMITATION**: Sequence children are not currently modeled as a Core Data relationship.
/// The `skills` array is intentionally empty until sequence children modeling is implemented.
/// When sequence children are properly modeled, this computed property should be updated to
/// fetch the actual child skills associated with this sequence.
struct SequenceMatrixView: View {
    @ObservedObject var sequence: Skill  // sequence skill (isSequence == true)

    /// Fetches the skills associated with this sequence.
    ///
    /// Returns the child skills that belong to this sequence.
    /// Child skills are Skills where parentSequence == this sequence.
    private var skills: [Skill] {
        // Fetch child skills using the parentSequence relationship
        if let childSkillsSet = sequence.childSkills as? Set<Skill> {
            return Array(childSkillsSet).sorted { skill1, skill2 in
                // Sort by sectionOrder first, then by name
                if skill1.sectionOrder != skill2.sectionOrder {
                    return skill1.sectionOrder < skill2.sectionOrder
                }
                return (skill1.name ?? "") < (skill2.name ?? "")
            }
        }
        return []
    }

    @State private var difficultyStatus: SectionDifficultyStatus?

    @State private var showingDeleteConfirmation = false
    @State private var errorMessage: String?
    
    private func recalculateStats() {
        guard !skills.isEmpty else {
            difficultyStatus = nil
            return
        }
        difficultyStatus = SectionDifficultyCalculations.calculateStuntsDifficulty(
            skills: skills,
            teamSize: teamSize
        )
    }
    let groups: [StuntGroup]
    let skillViewModel: SkillViewModel
    let viewContext: NSManagedObjectContext
    let teamSize: Int
    let onAddSkill: () -> Void  // Called with the sequence already captured in closure
    let onMoveSkill: (IndexSet, Int) -> Void
    let onDeleteSkill: (IndexSet) -> Void
    let onDeleteSequence: () -> Void
    let onToggleAssignment: (Skill, StuntGroup) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(sequence.name ?? "Unnamed Sequence")
                    .font(.headline)

                Spacer()

                if let status = difficultyStatus {
                HStack(spacing: 4) {
                    Image(
                            systemName: status.isMaxed
                            ? "checkmark.circle.fill" : "exclamationmark.circle"
                    )
                        .foregroundColor(status.isMaxed ? .green : .orange)
                        
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(status.formattedScore)
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(.primary)
                            Text(status.skillsNeeded)
                                .font(.caption)
                        .foregroundColor(.secondary)
                        }
                    }
                    .padding(.trailing, 8)
                }

                Button(action: onAddSkill) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text("Add Skill")
                    }
                    .font(.caption)
                }
                .buttonStyle(.bordered)

                // EditButton is disabled until sequence children modeling is implemented
                // EditButton()

                Button(role: .destructive) {
                    showingDeleteConfirmation = true
                } label: {
                    Label("Delete", systemImage: "trash")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
            .padding(.horizontal)

            if skills.isEmpty {
                // Empty state shown because sequence children are not yet modeled in Core Data
                // See documentation on the `skills` computed property above
                VStack(spacing: 16) {
                    Image(systemName: "star.circle")
                        .font(.system(size: 48))
                        .foregroundColor(.secondary)

                    Text("No Skills in Sequence")
                        .font(.headline)

                    Text("Add stunt skills to this sequence to assign stunt groups to them.")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)

                    Button(action: onAddSkill) {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                            Text("Add Skill to Sequence")
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
                .padding()
                .frame(maxWidth: .infinity)
            } else {
                ScrollView(.vertical, showsIndicators: true) {
                    VStack(alignment: .leading, spacing: 8) {
                        StuntMatrixHeaderRow(groups: groups)

                        ForEach(skills, id: \.objectID) { skill in
                            StuntMatrixSkillRow(
                                skill: skill,
                                groups: groups,
                                skillViewModel: skillViewModel,
                                viewContext: viewContext,
                                onToggleAssignment: onToggleAssignment
                            )
                        }
                    }
                    .padding()
                }
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color(UIColor.secondarySystemBackground))
                )
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal)
            }
        }
        .padding(.vertical)
        .confirmationDialog(
            "Delete '\(sequence.name ?? "Sequence")'?",
            isPresented: $showingDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete Sequence", role: .destructive) {
                onDeleteSequence()
            }
        } message: {
            let skillCount = skills.count
            let skillText = skillCount == 1 ? "1 skill" : "\(skillCount) skills"
            Text(
                "This will permanently delete the sequence and all \(skillText) within it. This action cannot be undone."
            )
        }
        .alert(
            "Error",
            isPresented: .constant(errorMessage != nil)
        ) {
            Button("OK") {
                errorMessage = nil
            }
        } message: {
            Text(errorMessage ?? "An unknown error occurred. Please try again.")
        }
        .onAppear {
            recalculateStats()
        }
        .onChange(of: skills.count) { _ in
            recalculateStats()
        }
        .onReceive(NotificationCenter.default.publisher(for: .skillAssignmentChanged)) { _ in
            recalculateStats()
        }
    }
}
