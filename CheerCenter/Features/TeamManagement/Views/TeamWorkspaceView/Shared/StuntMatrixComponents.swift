import CoreData
import SwiftUI

// MARK: - Shared Matrix Components

/// Shared header row for stunt matrix views showing group names
struct StuntMatrixHeaderRow: View {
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

/// Shared row component for displaying a skill with assignment toggles
struct StuntMatrixSkillRow: View {
    @ObservedObject var skill: Skill
    let groups: [StuntGroup]
    let skillViewModel: SkillViewModel
    let viewContext: NSManagedObjectContext
    let onToggleAssignment: ((Skill, StuntGroup) -> Void)?

    var body: some View {
        HStack(spacing: 12) {
            Text(skill.name ?? "Unknown Skill")
                .font(.subheadline)
                .frame(width: 160, alignment: .leading)
                .lineLimit(1)
                .truncationMode(.tail)

            ForEach(groups, id: \.objectID) { group in
                StuntMatrixAssignmentToggle(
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

/// Shared assignment toggle button with optimistic UI updates
struct StuntMatrixAssignmentToggle: View {
    @ObservedObject var skill: Skill
    @ObservedObject var group: StuntGroup
    let skillViewModel: SkillViewModel
    let viewContext: NSManagedObjectContext
    let onToggleAssignment: ((Skill, StuntGroup) -> Void)?

    @State private var isAssigned: Bool
    @State private var isLoading: Bool = false

    init(
        skill: Skill,
        group: StuntGroup,
        skillViewModel: SkillViewModel,
        viewContext: NSManagedObjectContext,
        onToggleAssignment: ((Skill, StuntGroup) -> Void)? = nil
    ) {
        self.skill = skill
        self.group = group
        self.skillViewModel = skillViewModel
        self.viewContext = viewContext
        self.onToggleAssignment = onToggleAssignment

        // Initialize state from model - use objectID comparison for consistency with computedIsAssigned
        let assignedGroups = skill.stuntGroups as? Set<StuntGroup> ?? []
        _isAssigned = State(
            initialValue: assignedGroups.contains { $0.objectID == group.objectID }
        )
    }

    private var computedIsAssigned: Bool {
        guard let stuntGroups = skill.stuntGroups as? Set<StuntGroup> else { return false }
        return stuntGroups.contains { $0.objectID == group.objectID }
    }

    var body: some View {
        Button(
            action: {
                if let customToggle = onToggleAssignment {
                    // Use custom toggle handler (for optimistic updates)
                    isAssigned.toggle()
                    customToggle(skill, group)
                } else {
                    // Use default toggle logic
                    toggleAssignment()
                }
            },
            label: {
                ZStack {
                    RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                        .stroke(
                            isAssigned ? Color.accentColor : Color.gray.opacity(0.4),
                            lineWidth: 1
                        )
                        .background(
                            RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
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
        .frame(width: 72)
        .buttonStyle(.plain)
        .accessibilityLabel("\(group.name ?? "Group") assigned to \(skill.name ?? "Skill")")
        .accessibilityValue(isAssigned ? "Assigned" : "Not Assigned")
        .onReceive(skill.objectWillChange) { _ in
            // Re-sync state when model changes from another source
            let newVal = computedIsAssigned
            self.isAssigned = newVal
        }
        .onReceive(group.objectWillChange) { _ in
            // Re-sync state when group changes (e.g., skills relationship updated)
            let newVal = computedIsAssigned
            self.isAssigned = newVal
        }
    }

    private func toggleAssignment() {
        // Optimistic update - toggle immediately for responsive UI
        let wasAssigned = computedIsAssigned
        isAssigned = !wasAssigned
        
        if wasAssigned {
            skillViewModel.unassignStuntGroup(group, from: skill, context: viewContext)
        } else {
            skillViewModel.assignStuntGroup(group, to: skill, context: viewContext)
        }
        // Note: onReceive handlers will sync state if Core Data update differs from optimistic value
    }
}

// MARK: - Shared Helper Functions

/// Calculate assignment statistics for a matrix
func calculateMatrixAssignmentStats(skills: [Skill], groups: [StuntGroup]) -> (
    assigned: Int, total: Int
) {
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
