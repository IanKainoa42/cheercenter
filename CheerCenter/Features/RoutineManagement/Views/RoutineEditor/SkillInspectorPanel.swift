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
    let onDismiss: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @State private var showingDeleteConfirmation = false

    enum ActiveSheet: Identifiable {
        case assignment
        case moveSection

        var id: String {
            switch self {
            case .assignment: return "assignment"
            case .moveSection: return "moveSection"
            }
        }
    }

    @State private var activeSheet: ActiveSheet?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                switch mode {
                case .none:
                    emptyStateView
                case .edit:
                    if let skill = selectedSkill {
                        EditSkillView(skill: skill) {
                            onDismiss()
                        }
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
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        onDismiss()
                    }
                    .fontWeight(.bold)
                }
            }
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .assignment:
                if let skill = selectedSkill {
                    SkillAssignmentView(
                        skill: skill,
                        forceStuntGroupAssignment: skillViewModel.isStuntOrTossSkill(skill)
                    )
                    .environmentObject(skillViewModel)
                    .environmentObject(stuntGroupViewModel)
                }
            case .moveSection:
                if let routine = selectedSkills.first?.routine {
                    MoveSectionSheet(
                        currentRoutine: routine,
                        // ⚡ Bolt: Pass excludedSections as a native Set to avoid redundant Array allocation and allow O(1) containment checks.
                        excludedSections: Set(selectedSkills.lazy.map { $0.sectionOrder }),
                        onSectionChosen: { targetSectionOrder in
                            moveSelectedSkills(toSectionOrder: targetSectionOrder)
                            activeSheet = nil
                        },
                        onCancel: { activeSheet = nil }
                    )
                }
            }
        }
        .alert("Delete Skills", isPresented: $showingDeleteConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                deleteSelectedSkills()
            }
        } message: {
            if selectedSkills.count == 1 {
                Text(
                    "Are you sure you want to delete '\(selectedSkills.first?.name ?? "this skill")'? This action cannot be undone."
                )
            } else {
                Text(
                    "Are you sure you want to delete \(selectedSkills.count) skills? This action cannot be undone."
                )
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
        EmptyStateView(
            systemImage: "sidebar.right",
            title: "Inspector",
            message: "Select a skill to edit or assign"
        ) {
            EmptyView()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var bulkSkillsView: some View {
        BulkSkillActionsView(
            selectedSkills: selectedSkills,
            onAssignAthletes: {
                activeSheet = .assignment
            },
            onMoveToSection: {
                activeSheet = .moveSection
            },
            onDelete: {
                showingDeleteConfirmation = true
            }
        )
        .environmentObject(skillViewModel)
    }

    private func deleteSelectedSkills() {
        for skill in selectedSkills {
            skillViewModel.deleteSkill(skill, context: viewContext)
        }

        do {
            try viewContext.save()
            onSkillUpdated()
            onDismiss()
        } catch {
            AppLogger.coreData("Error deleting skills: \(error)", level: .error)
        }
    }

    private func moveSelectedSkills(toSectionOrder targetSectionOrder: Int16) {
        guard !selectedSkills.isEmpty else {
            return
        }
        
        for skill in selectedSkills {
            skill.sectionOrder = targetSectionOrder
        }
        
        do {
            try viewContext.save()
            // Post notification to trigger UI refresh
            NotificationCenter.default.post(name: .skillAssignmentChanged, object: nil)
            onSkillUpdated()
        } catch {
            AppLogger.coreData("Failed to move skills: \(error)", level: .error)
        }
    }
}
