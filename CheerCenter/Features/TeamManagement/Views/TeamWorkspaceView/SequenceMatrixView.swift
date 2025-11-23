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

    private var assignmentStats: (assigned: Int, total: Int) {
        let total = skills.count * groups.count
        let assigned = skills.reduce(0) { count, skill in
            let skillGroups = skill.stuntGroups as? Set<StuntGroup> ?? []
            // Count how many of the displayed groups are assigned to this skill
            let relevantAssignments = skillGroups.filter { group in
                groups.contains { $0.objectID == group.objectID }
            }
            return count + relevantAssignments.count
        }
        return (assigned, total)
    }

    @State private var showingDeleteConfirmation = false
    @State private var errorMessage: String?
    let groups: [StuntGroup]
    let skillViewModel: SkillViewModel
    let viewContext: NSManagedObjectContext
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

                let stats = assignmentStats
                HStack(spacing: 4) {
                    Image(
                        systemName: stats.assigned == stats.total
                            ? "checkmark.circle.fill" : "exclamationmark.circle"
                    )
                    .foregroundColor(stats.assigned == stats.total ? .green : .orange)
                    Text("\(stats.assigned)/\(stats.total) Assigned")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(.trailing, 8)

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
                ScrollView([.horizontal, .vertical]) {
                    VStack(alignment: .leading, spacing: 8) {
                        StuntSequencesHeaderRow(groups: groups)

                        ForEach(skills, id: \.objectID) { skill in
                            StuntSequencesRow(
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
            titleVisibility: .visible,
            actions: {
                Button("Delete Sequence", role: .destructive) {
                    onDeleteSequence()
                }
            },
            message: {
                let skillCount = skills.count
                let skillText = skillCount == 1 ? "1 skill" : "\(skillCount) skills"
                Text(
                    "This will permanently delete the sequence and all \(skillText) within it. This action cannot be undone."
                )
            }
        )
        .alert(
            "Error",
            isPresented: .constant(errorMessage != nil),
            actions: {
                Button("OK") {
                    errorMessage = nil
                }
            },
            message: {
                Text(errorMessage ?? "An unknown error occurred. Please try again.")
            }
        )
    }
}

// MARK: - Stunt Sequences Matrix Components

private struct StuntSequencesHeaderRow: View {
    let groups: [StuntGroup]

    var body: some View {
        HStack(spacing: 12) {
            Text("Skill")
                .font(.caption.weight(.semibold))
                .frame(width: 160, alignment: .leading)

            ForEach(groups, id: \.objectID) { group in
                Text(group.name ?? "Group")
                    .font(.caption.weight(.semibold))
                    .frame(width: 72)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }
        }
    }
}

private struct StuntSequencesRow: View {
    @ObservedObject var skill: Skill
    let groups: [StuntGroup]
    let skillViewModel: SkillViewModel
    let viewContext: NSManagedObjectContext
    let onToggleAssignment: (Skill, StuntGroup) -> Void

    var body: some View {
        HStack(spacing: 12) {
            Text(skill.name ?? "Unknown Skill")
                .font(.subheadline)
                .frame(width: 160, alignment: .leading)
                .lineLimit(1)
                .truncationMode(.tail)

            ForEach(groups, id: \.objectID) { group in
                StuntAssignmentToggle(
                    skill: skill,
                    group: group,
                    skillViewModel: skillViewModel,
                    viewContext: viewContext,
                    onToggleAssignment: onToggleAssignment
                )
            }
        }
    }
}

private struct StuntAssignmentToggle: View {
    @ObservedObject var skill: Skill
    @ObservedObject var group: StuntGroup
    let skillViewModel: SkillViewModel
    let viewContext: NSManagedObjectContext
    let onToggleAssignment: (Skill, StuntGroup) -> Void
    @State private var isAssigned: Bool
    @State private var isLoading: Bool = false  // Kept for potential future use, but not used in optimistic update

    init(
        skill: Skill,
        group: StuntGroup,
        skillViewModel: SkillViewModel,
        viewContext: NSManagedObjectContext,
        onToggleAssignment: @escaping (Skill, StuntGroup) -> Void
    ) {
        self.skill = skill
        self.group = group
        self.skillViewModel = skillViewModel
        self.viewContext = viewContext
        self.onToggleAssignment = onToggleAssignment
        // Initialize the state from the model once
        _isAssigned = State(
            initialValue: (skill.stuntGroups as? Set<StuntGroup> ?? []).contains(group))
    }

    var body: some View {
        Button(
            action: {
                // Optimistically update the UI
                isAssigned.toggle()
                // Trigger the background save
                onToggleAssignment(skill, group)
            },
            label: {
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(
                            isAssigned ? Color.accentColor : Color.gray.opacity(0.4), lineWidth: 1
                        )
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(isAssigned ? Color.accentColor : Color.clear)
                        )
                        .frame(width: 44, height: 44)

                    if isLoading {
                        ProgressView()
                            .scaleEffect(0.75)
                    } else {
                        if isAssigned {
                            Image(systemName: "checkmark")
                                .foregroundColor(.white)
                        }
                    }
                }
            }
        )
        .buttonStyle(.plain)
        .accessibilityLabel("\(group.name ?? "Group") assigned to \(skill.name ?? "Skill")")
        .accessibilityValue(isAssigned ? "Assigned" : "Not Assigned")
        .onReceive(skill.objectWillChange) { _ in
            // If the underlying model changes from another source, re-sync the local state.
            self.isAssigned = (skill.stuntGroups as? Set<StuntGroup> ?? []).contains(group)
        }
    }
}
