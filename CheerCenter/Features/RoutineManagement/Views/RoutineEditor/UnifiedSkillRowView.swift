import CoreData
import SwiftUI

/// Individual skill row view with assignment status and selection handling
/// Refactored to use StandardSkillRow for consistent UI.
struct UnifiedSkillRowView: View {
    @ObservedObject var skill: Skill
    let isSelected: Bool
    let isMultiSelectMode: Bool
    let onTap: () -> Void
    let onToggleSelection: () -> Void

    // Action callbacks for skill interactions
    let onEdit: ((Skill) -> Void)?
    let onDelete: ((Skill) -> Void)?
    let onReplace: ((Skill) -> Void)?
    let onAssign: ((Skill) -> Void)?
    let onDuplicate: ((Skill) -> Void)?

    @EnvironmentObject var skillViewModel: SkillViewModel

    init(
        skill: Skill,
        isSelected: Bool,
        isMultiSelectMode: Bool,
        onTap: @escaping () -> Void,
        onToggleSelection: @escaping () -> Void,
        onEdit: ((Skill) -> Void)? = nil,
        onDelete: ((Skill) -> Void)? = nil,
        onReplace: ((Skill) -> Void)? = nil,
        onAssign: ((Skill) -> Void)? = nil,
        onDuplicate: ((Skill) -> Void)? = nil
    ) {
        self.skill = skill
        self.isSelected = isSelected
        self.isMultiSelectMode = isMultiSelectMode
        self.onTap = onTap
        self.onToggleSelection = onToggleSelection
        self.onEdit = onEdit
        self.onDelete = onDelete
        self.onReplace = onReplace
        self.onAssign = onAssign
        self.onDuplicate = onDuplicate
    }

    private var skillInstanceCount: Int {
        // Check if this is a stunt/toss skill (uses stunt group assignment)
        if skillViewModel.isStuntOrTossSkill(skill) {
            // For stunt groups: 1 stunt group = 1 skill instance (regardless of group size)
            if let stuntGroups = skill.stuntGroups as? Set<StuntGroup> {
                return stuntGroups.count
            }
            return 0
        } else {
            // For individual skills (tumbling, jumps): 1 athlete = 1 skill instance
            return skill.athletes?.count ?? 0
        }
    }

    private var assignmentText: String {
        // Check if this is a stunt/toss skill (uses stunt group assignment)
        if skillViewModel.isStuntOrTossSkill(skill) {
            if let stuntGroups = skill.stuntGroups as? Set<StuntGroup>, !stuntGroups.isEmpty {
                return "\(stuntGroups.count) groups"
            } else {
                return "No stunt groups assigned"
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

    var body: some View {
        StandardSkillRow(
            skill: skill,
            isSelected: isSelected,
            selectionMode: isMultiSelectMode ? .multi : .none,
            assignmentText: assignmentText,
            showDifficulty: true,
            onToggleSelection: onToggleSelection,
            onTap: isMultiSelectMode ? onToggleSelection : onTap
        )
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                .fill(isSelected ? AppConfiguration.Colors.primary.opacity(0.1) : Color.clear)
        )
        .contextMenu {
            skillContextMenu
        }
    }

    @ViewBuilder
    private var skillContextMenu: some View {
        // Edit skill option
        if let onEdit = onEdit {
            Button(action: {
                onEdit(skill)
            }) {
                Label("Edit Skill", systemImage: "pencil")
            }
        }

        // Assign skill option
        if let onAssign = onAssign {
            Button(action: {
                onAssign(skill)
            }) {
                let isStunt = skillViewModel.isStuntOrTossSkill(skill)
                let hasAssignments = isStunt ? !(skill.stuntGroups?.allObjects.isEmpty ?? true) : !(skill.athletes?.allObjects.isEmpty ?? true)

                Label(
                    isStunt
                        ? (hasAssignments ? "Modify Groups" : "Assign Groups")
                        : (hasAssignments ? "Modify Athletes" : "Assign Athletes"),
                    systemImage: isStunt ? "person.3.fill" : "person.fill"
                )
            }
        }

        // Replace skill option
        if let onReplace = onReplace {
            Button(action: {
                onReplace(skill)
            }) {
                Label("Replace Skill", systemImage: "arrow.triangle.2.circlepath")
            }
        }

        // Duplicate skill option
        if let onDuplicate = onDuplicate {
            Button(action: {
                onDuplicate(skill)
            }) {
                Label("Duplicate Skill", systemImage: "doc.on.doc")
            }
        }

        Divider()

        // Delete skill option
        if let onDelete = onDelete {
            Button(
                role: .destructive,
                action: {
                    onDelete(skill)
                }
            ) {
                Label("Delete Skill", systemImage: "trash")
            }
        }
    }
}
