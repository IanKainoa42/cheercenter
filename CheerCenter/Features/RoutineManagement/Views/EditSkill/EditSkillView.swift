//
//  EditSkillView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/20/24.
//

import CoreData
import SwiftUI

/// Main view for editing skill properties and managing assignments
/// Extracted components are in EditSkillView/ directory
struct EditSkillView: View {
    let skill: Skill
    let onDismiss: (() -> Void)?
    @StateObject private var viewModel: EditSkillViewModel

    @EnvironmentObject var skillViewModel: SkillViewModel
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.dismiss) private var environmentDismiss
    @Environment(\.managedObjectContext) private var viewContext

    enum ActiveSheet: Identifiable {
        case skillSelection
        case assignment

        var id: String {
            switch self {
            case .skillSelection: return "skillSelection"
            case .assignment: return "assignment"
            }
        }
    }

    @State private var showingDeleteConfirmation = false
    @State private var activeSheet: ActiveSheet?
    @State private var showingMoveMenu = false
    @State private var showingDuplicateConfirmation = false

    init(skill: Skill, onDismiss: (() -> Void)?) {
        self.skill = skill
        self.onDismiss = onDismiss
        self._viewModel = StateObject(wrappedValue: EditSkillViewModel(skill: skill))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Skill info header
                SkillInfoHeader(
                    skill: skill,
                    assignmentStatus: AssignmentStatusIndicator(skill: skill)
                )

                // Basic skill info (read-only)
                EditSkillDetailsSection(
                    skill: skill,
                    onUpdateCategory: updateSkillCategory
                )

                // Assignments section
                AssignmentsSection(
                    skill: skill,
                    skillViewModel: skillViewModel,
                    sortedAthletes: viewModel.sortedAthletes,
                    sortedStuntGroups: viewModel.sortedStuntGroups
                )

                // Performance analytics
                let performanceSummary = skillViewModel.teamPerformanceSummary(for: skill)
                if performanceSummary.hasData {
                    SkillPerformanceSection(summary: performanceSummary)
                }

                // Action buttons
                ActionButtonsSection(
                    skill: skill,
                    skillViewModel: skillViewModel,
                    activeSheet: $activeSheet,
                    showingMoveMenu: $showingMoveMenu,
                    showingDuplicateConfirmation: $showingDuplicateConfirmation,
                    showingDeleteConfirmation: $showingDeleteConfirmation,
                    onDismiss: onDismiss,
                    environmentDismiss: environmentDismiss
                )
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationTitle("Edit Skill")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .skillSelection:
                SkillReplacementView(skill: skill)
                    .environmentObject(skillViewModel)
            case .assignment:
                SkillAssignmentView(
                    skill: skill,
                    forceStuntGroupAssignment: skillViewModel.isStuntOrTossSkill(skill)
                )
                .environmentObject(skillViewModel)
                .environmentObject(stuntGroupViewModel)
            }
        }
        .onChange(of: activeSheet) { _, newValue in
            if newValue == nil { viewModel.refresh() }
        }
        .alert("Delete Skill", isPresented: $showingDeleteConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                deleteSkill()
            }
        } message: {
            Text("Are you sure you want to delete this skill? This action cannot be undone.")
        }
        .confirmationDialog("Move Skill", isPresented: $showingMoveMenu) {
            ForEach(1...10, id: \.self) { sectionNumber in
                if Int16(sectionNumber) != skill.sectionOrder {
                    Button("Section \(sectionNumber)") {
                        moveSkillToSection(Int16(sectionNumber))
                    }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Select a section to move this skill to")
        }
        .alert("Duplicate Skill", isPresented: $showingDuplicateConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Duplicate") {
                duplicateSkill()
            }
        } message: {
            Text("This will create a copy of '\(skill.name ?? "this skill")' in the same section.")
        }
    }

    // MARK: - Helper Methods

    private func deleteSkill() {
        skillViewModel.deleteSkill(
            skill, context: PersistenceController.shared.container.viewContext)
        if let onDismiss = onDismiss {
            onDismiss()
        } else {
            environmentDismiss()
        }
    }

    private func moveSkillToSection(_ sectionNumber: Int16) {
        let skillService = SkillManagementService(context: viewContext)
        skillService.moveSkill(skill, toSectionNumber: sectionNumber)

        // Update the skill's section name to match the new section number
        skill.sectionName = "Section \(sectionNumber)"

        do {
            try viewContext.save()
            if let onDismiss = onDismiss {
                onDismiss()
            } else {
                environmentDismiss()
            }
        } catch {
            AppLogger.error("Error moving skill: \(error.localizedDescription)", category: .ui)
        }
    }

    private func duplicateSkill() {
        let skillService = SkillManagementService(context: viewContext)

        // Create a duplicate with a modified name
        let duplicateName = "\(skill.name ?? "Skill") (Copy)"

        if skill.isSequence, let sequenceSkills = skill.sequenceSkills {
            guard let routine = skill.routine else {
                AppLogger.error(
                    "Error: Cannot duplicate skill - routine is nil", category: .business)
                return
            }
            _ = skillService.addSkill(
                to: routine,
                name: duplicateName,
                difficulty: skill.difficulty ?? "Level Appropriate",
                sectionName: skill.sectionName ?? "Section 1",
                sectionNumber: skill.sectionOrder,
                isSequence: true,
                sequenceSkills: sequenceSkills,
                categoryName: (skill.category?.value(forKey: "name") as? String)
            )
        } else {
            guard let routine = skill.routine else {
                AppLogger.error(
                    "Error: Cannot duplicate skill - routine is nil", category: .business)
                return
            }
            _ = skillService.addSkill(
                to: routine,
                name: duplicateName,
                difficulty: skill.difficulty ?? "Level Appropriate",
                sectionName: skill.sectionName ?? "Section 1",
                sectionNumber: skill.sectionOrder,
                categoryName: (skill.category?.value(forKey: "name") as? String)
            )
        }

        do {
            try viewContext.save()
            if let onDismiss = onDismiss {
                onDismiss()
            } else {
                environmentDismiss()
            }
        } catch {
            AppLogger.error("Error duplicating skill: \(error.localizedDescription)", category: .ui)
        }
    }

    private func updateSkillCategory(to categoryName: String) {
        let skillService = SkillManagementService(context: viewContext)
        skillService.updateSkill(skill, categoryName: categoryName)

        do {
            try viewContext.save()
            viewModel.refresh()
        } catch {
            AppLogger.error(
                "Error updating skill category: \(error.localizedDescription)", category: .ui)
        }
    }

    #Preview {
        let context = PersistenceController.shared.container.viewContext
        let skill = Skill(context: context)
        skill.id = UUID()
        skill.name = "Back Handspring"
        skill.difficulty = "Level Appropriate"
        skill.sectionOrder = 1

        let skillViewModel = SkillViewModel()
        let stuntGroupViewModel = StuntGroupViewModel()

        return EditSkillView(skill: skill, onDismiss: nil)
            .environmentObject(skillViewModel)
            .environmentObject(stuntGroupViewModel)
    }
}
