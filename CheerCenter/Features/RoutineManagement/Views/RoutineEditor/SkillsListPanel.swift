import CoreData
import SwiftUI
import UIKit

/// Middle panel showing skills for selected section with multi-select and drag-to-move functionality
struct SkillsListPanel: View {
    let routine: Routine
    let selectedSection: Int16?
    let skills: [Skill]
    @Binding var selectedSkills: Set<Skill>
    @Binding var isMultiSelectMode: Bool
    let onSkillSelected: (Skill) -> Void
    let onBulkAction: (BulkAction) -> Void

    // Scoring engine for setup guide
    @ObservedObject var scoringEngine: RoutineScoringEngine
    let isRoutineFullySetup: Bool

    @EnvironmentObject var skillViewModel: SkillViewModel
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.managedObjectContext)
    private var viewContext

    @State private var showingMoveMenu = false
    @State private var targetSectionForMove: Int16?
    @State private var showingAddSkill = false
    @State private var showingBulkAdd = false

    // Skill action sheet states
    @State private var skillToEdit: Skill?
    @State private var showingEditSkill = false
    @State private var skillToAssign: Skill?
    @State private var showingAssignSkill = false
    @State private var skillToReplace: Skill?
    @State private var showingReplaceSkill = false
    @State private var skillToDelete: Skill?
    @State private var showingDeleteConfirmation = false

    // Memoized section order to prevent redundant calculations
    private let sectionOrder: [Int16]

    private var navigationTitleText: String {
        if let section = selectedSection {
            return getSectionName(for: section)
        }
        return "Skills"
    }

    private var headerTitleText: String {
        if let section = selectedSection {
            return getSectionName(for: section)
        }
        return "All Skills"
    }

    private func getSectionName(for number: Int16) -> String {
        let sections = routine.sections?.allObjects as? [Section] ?? []
        if let section = sections.first(where: { $0.order == number }) {
            return section.name ?? "Section \(number)"
        }
        return "Section \(number)"
    }

    init(
        routine: Routine, selectedSection: Int16?, skills: [Skill],
        selectedSkills: Binding<Set<Skill>>, isMultiSelectMode: Binding<Bool>,
        onSkillSelected: @escaping (Skill) -> Void, onBulkAction: @escaping (BulkAction) -> Void,
        scoringEngine: RoutineScoringEngine? = nil, isRoutineFullySetup: Bool = true
    ) {
        self.routine = routine
        self.selectedSection = selectedSection
        self.skills = skills
        self._selectedSkills = selectedSkills
        self._isMultiSelectMode = isMultiSelectMode
        self.onSkillSelected = onSkillSelected
        self.onBulkAction = onBulkAction
        // Default to a new engine if none provided (though it should be provided)
        self.scoringEngine = scoringEngine ?? RoutineScoringEngine()
        self.isRoutineFullySetup = isRoutineFullySetup

        // Calculate section order once during initialization
        let allSkills = routine.skills?.allObjects as? [Skill] ?? []
        self.sectionOrder = Set(allSkills.lazy.map { $0.sectionOrder }).sorted()
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header with section info and actions
            headerView

            Divider()

            // Skills list
            skillsListView
        }
        .navigationTitle(navigationTitleText)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // Primary actions - always visible
            ToolbarItem(placement: .primaryAction) {
                Menu(
                    content: {
                        Button("Add Skill") {
                            showingAddSkill = true
                        }
                        Button("Bulk Add Skills") {
                            showingBulkAdd = true
                        }
                        Divider()
                        Button(isMultiSelectMode ? "Exit Multi-Select" : "Multi-Select") {
                            isMultiSelectMode.toggle()
                            if !isMultiSelectMode {
                                selectedSkills.removeAll()
                            }
                        }
                    },
                    label: {
                        Image(systemName: "ellipsis.circle")
                            .accessibilityLabel("Section Actions")
                    }
                )
            }

            // Selection management
            if !selectedSkills.isEmpty {
                ToolbarItem(placement: .primaryAction) {
                    Button("Clear (\(selectedSkills.count))") {
                        selectedSkills.removeAll()
                    }
                    .accessibilityLabel("Clear Selection")
                }

                ToolbarItem(placement: .primaryAction) {
                    Menu(
                        content: {
                            Button("Assign Athletes") {
                                onBulkAction(BulkAction.assign)
                            }
                            .accessibilityLabel("Assign Athletes to Selected Skills")

                            Menu("Move to Section") {
                                ForEach(sectionOrder, id: \.self) { sectionNumber in
                                    if sectionNumber != selectedSection {
                                        Button("Section \(sectionNumber)") {
                                            onBulkAction(.move(sectionNumber))
                                        }
                                    }
                                }
                            }
                            .accessibilityLabel("Move Skills to Different Section")

                            Divider()

                            Button("Delete Skills", role: .destructive) {
                                onBulkAction(.delete)
                            }
                            .accessibilityLabel("Delete Selected Skills")
                        },
                        label: {
                            Text("Actions")
                                .fontWeight(.semibold)
                        }
                    )
                }
            }
        }
        .sheet(isPresented: $showingAddSkill) {
            if let section = selectedSection {
                NavigationStack {
                    UnifiedSkillPickerView(
                        routine: routine,
                        sectionName: "Section \(section)",
                        sectionNumber: section,
                        selectionMode: .single
                    )
                    .environmentObject(skillViewModel)
                    .environmentObject(stuntGroupViewModel)
                }
            }
        }
        .sheet(isPresented: $showingBulkAdd) {
            if let section = selectedSection {
                NavigationStack {
                    UnifiedSkillPickerView(
                        routine: routine,
                        sectionName: "Section \(section)",
                        sectionNumber: section,
                        selectionMode: .multi
                    )
                    .environmentObject(skillViewModel)
                    .environmentObject(stuntGroupViewModel)
                }
            }
        }
        .sheet(isPresented: $showingEditSkill) {
            if let skill = skillToEdit {
                NavigationStack {
                    EditSkillView(skill: skill) {
                        skillToEdit = nil
                        showingEditSkill = false
                    }
                    .environmentObject(skillViewModel)
                    .navigationTitle("Edit Skill")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") {
                                skillToEdit = nil
                                showingEditSkill = false
                            }
                            .fontWeight(.bold)
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $showingAssignSkill) {
            if let skill = skillToAssign {
                SkillAssignmentView(
                    skill: skill,
                    forceStuntGroupAssignment: skillViewModel.isStuntOrTossSkill(skill)
                )
                .environmentObject(skillViewModel)
                .environmentObject(stuntGroupViewModel)
            }
        }
        .sheet(isPresented: $showingReplaceSkill) {
            if let skill = skillToReplace {
                SkillReplacementView(skill: skill)
                    .environmentObject(skillViewModel)
            }
        }
        .alert("Delete Skill", isPresented: $showingDeleteConfirmation) {
            Button("Cancel", role: .cancel) {
                skillToDelete = nil
            }
            Button("Delete", role: .destructive) {
                if let skill = skillToDelete {
                    deleteSkill(skill)
                }
                skillToDelete = nil
            }
        } message: {
            if let skill = skillToDelete {
                Text(
                    "Are you sure you want to delete '\(skill.name ?? "this skill")'? This action cannot be undone."
                )
            }
        }
    }

    private var headerView: some View {
        VStack(spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(headerTitleText)
                        .font(.headline)
                        .fontWeight(.semibold)

                    Text("\(skills.count) skills")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                Spacer()

                // Multi-select toggle
                Button(
                    action: {
                        isMultiSelectMode.toggle()
                        if !isMultiSelectMode {
                            selectedSkills.removeAll()
                        }
                    },
                    label: {
                        HStack(spacing: 4) {
                            Image(
                                systemName: isMultiSelectMode ? "checkmark.circle.fill" : "circle")
                            Text(isMultiSelectMode ? "Multi-Select" : "Select")
                        }
                        .font(.subheadline)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                                .fill(
                                    isMultiSelectMode
                                        ? Color.accentColor.opacity(0.1)
                                        : Color.secondary.opacity(0.1))
                        )
                        .foregroundColor(isMultiSelectMode ? .accentColor : .secondary)
                    }
                )
                .buttonStyle(.plain)
            }

            // Selection summary
            if !selectedSkills.isEmpty {
                HStack {
                    Text("\(selectedSkills.count) selected")
                        .font(.subheadline)
                        .foregroundColor(.accentColor)

                    Spacer()

                    BulkSelectionButton(
                        isSelectedAll: false, // In this context it acts as "Select All"
                        action: { selectedSkills = Set(skills) },
                        foregroundColor: .accentColor,
                        alignment: .trailing
                    )
                    .buttonStyle(.plain)
                }
            }
        }
        .padding()
    }

    private var emptyStateView: some View {
        ListEmptyStateView(
            systemImage: "star.circle",
            title: "No Skills Yet",
            message: "Add skills to build this section"
        ) {
            VStack(spacing: AppConfiguration.UI.smallPadding) {
                Button {
                    showingAddSkill = true
                } label: {
                    Label("Add First Skill", systemImage: "plus")
                        .font(.headline)
                        .padding(.horizontal, AppConfiguration.UI.largePadding)
                        .padding(.vertical, AppConfiguration.UI.mediumPadding)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

                Button("Bulk Add Skills") {
                    showingBulkAdd = true
                }
                .buttonStyle(.bordered)
                .controlSize(.regular)
                .accessibilityLabel("Bulk Add Multiple Skills")
            }
        }
    }

    @ViewBuilder
    private var skillsListView: some View {
        if skills.isEmpty {
            emptyStateView
        } else {
            List {
                ForEach(skills, id: \Skill.objectID) { skill in
                    // Check if this is a sequence - if so, show it with nested children
                    if skill.isSequence {
                        SequenceRowView(
                            sequence: skill,
                            isSelected: selectedSkills.contains(skill),
                            isMultiSelectMode: isMultiSelectMode,
                            onTap: {
                                onSkillSelected(skill)
                            },
                            onToggleSelection: {
                                toggleSkillSelection(skill)
                            }
                        )
                        .environmentObject(skillViewModel)
                        .draggable(skill.transferData)
                    } else {
                        UnifiedSkillRowView(
                            skill: skill,
                            isSelected: selectedSkills.contains(skill),
                            isMultiSelectMode: isMultiSelectMode,
                            onTap: {
                                onSkillSelected(skill)
                            },
                            onToggleSelection: {
                                toggleSkillSelection(skill)
                            },
                            onEdit: { skill in
                                skillToEdit = skill
                                showingEditSkill = true
                            },
                            onDelete: { skill in
                                skillToDelete = skill
                                showingDeleteConfirmation = true
                            },
                            onReplace: { skill in
                                skillToReplace = skill
                                showingReplaceSkill = true
                            },
                            onAssign: { skill in
                                skillToAssign = skill
                                showingAssignSkill = true
                            },
                            onDuplicate: { skill in
                                duplicateSkill(skill)
                            }
                        )
                        .environmentObject(skillViewModel)
                        .draggable(skill.transferData)
                    }
                }
                .onMove(perform: moveSkills)
            }
            .listStyle(.insetGrouped)
        }
    }

    // Helper to get child skills for a sequence
    private func childSkills(for sequence: Skill) -> [Skill] {
        if let childSkillsSet = sequence.childSkills as? Set<Skill> {
            return Array(childSkillsSet).sorted { skill1, skill2 in
                if skill1.sectionOrder != skill2.sectionOrder {
                    return skill1.sectionOrder < skill2.sectionOrder
                }
                return (skill1.name ?? "") < (skill2.name ?? "")
            }
        }
        return []
    }

    private func toggleSkillSelection(_ skill: Skill) {
        if selectedSkills.contains(skill) {
            selectedSkills.remove(skill)
        } else {
            selectedSkills.insert(skill)
        }
    }

    private func moveSkills(from source: IndexSet, to destination: Int) {
        // Reorder skills within the section and persist to Core Data
        var updatedSkills = skills
        updatedSkills.move(fromOffsets: source, toOffset: destination)

        // Update displayOrder for all skills based on new positions
        for (index, skill) in updatedSkills.enumerated() {
            skill.displayOrder = Int16(index)
        }

        // Save changes to Core Data
        do {
            try viewContext.save()
            NotificationCenter.default.post(name: .skillAssignmentChanged, object: nil)
        } catch {
            AppLogger.error("Error reordering skills: \(error.localizedDescription)", category: .ui)
        }
    }

    private func deleteSkill(_ skill: Skill) {
        skillViewModel.deleteSkill(skill, context: viewContext)

        // Save context and notify of changes
        do {
            try viewContext.save()
            NotificationCenter.default.post(name: .skillAssignmentChanged, object: nil)
        } catch {
            AppLogger.error("Error deleting skill: \(error.localizedDescription)", category: .ui)
        }
    }

    private func duplicateSkill(_ skill: Skill) {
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
            NotificationCenter.default.post(name: .skillAssignmentChanged, object: nil)
        } catch {
            AppLogger.error("Error duplicating skill: \(error.localizedDescription)", category: .ui)
        }
    }
}
