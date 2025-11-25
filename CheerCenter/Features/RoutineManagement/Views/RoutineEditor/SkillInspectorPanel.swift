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
                if mode != .edit {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button("Done") {
                            onDismiss()
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $showingAssignment) {
            if let skill = selectedSkill {
                SkillAssignmentView(
                    skill: skill,
                    forceStuntGroupAssignment: skillViewModel.isStuntOrTossSkill(skill)
                )
                .environmentObject(skillViewModel)
                .environmentObject(stuntGroupViewModel)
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
        SkillInspectorEmptyState()
    }

    private var bulkSkillsView: some View {
        BulkSkillActionsView(
            selectedSkills: selectedSkills,
            onAssignAthletes: {
                showingAssignment = true
            },
            onMoveToSection: {
                showingMoveSection = true
            },
            onDelete: {
                showingDeleteConfirmation = true
            }
        )
        .environmentObject(skillViewModel)
        .sheet(isPresented: $showingMoveSection) {
            MoveSectionSheet(
                currentRoutine: selectedSkill?.routine,
                excludedSections: Array(Set(selectedSkills.compactMap { $0.sectionName })),
                onSectionChosen: { targetSection in
                    moveSelectedSkills(toSection: targetSection)
                    showingMoveSection = false
                },
                onCancel: { showingMoveSection = false }
            )
        }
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

    private func moveSelectedSkills(toSection targetSection: String) {
        guard !selectedSkills.isEmpty, let skill = selectedSkills.first, skill.routine != nil else {
            return
        }
        let skillService = SkillManagementService(context: viewContext)
        for skill in selectedSkills {
            skillService.moveSkill(skill, toSection: targetSection)
        }
        do {
            try viewContext.save()
            onSkillUpdated()
        } catch {
            AppLogger.coreData("Failed to move skills: \(error)", level: .error)
        }
    }
}
