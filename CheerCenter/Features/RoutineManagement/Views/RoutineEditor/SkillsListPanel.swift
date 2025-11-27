import CoreData
import SwiftUI

/// Middle panel showing skills for selected section with multi-select and drag-to-move functionality
struct SkillsListPanel: View {
    let routine: Routine
    let selectedSection: Int16?
    let skills: [Skill]
    @Binding var selectedSkills: Set<NSManagedObjectID>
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
    @State private var showingCreateSequence = false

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
        selectedSection.map { "Section \($0)" } ?? "Skills"
    }

    private var headerTitleText: String {
        selectedSection.map { "Section \($0)" } ?? "All Skills"
    }

    init(
        routine: Routine, selectedSection: Int16?, skills: [Skill],
        selectedSkills: Binding<Set<NSManagedObjectID>>, isMultiSelectMode: Binding<Bool>,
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
        self.sectionOrder = Set(allSkills.map { $0.sectionOrder }).sorted()
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header with section info and actions
            headerView

            Divider()

            // Skills list
            if skills.isEmpty {
                emptyStateView
            } else {
                skillsListView
            }
        }
        .navigationTitle(navigationTitleText)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // Primary actions - always visible
            ToolbarItem(placement: .navigationBarTrailing) {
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
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Clear (\(selectedSkills.count))") {
                        selectedSkills.removeAll()
                    }
                    .accessibilityLabel("Clear Selection")
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu(
                        content: {
                            // Only show Create Sequence if selected skills are valid for sequences
                            if canCreateSequence(from: Array(selectedSkills)) {
                                Button(action: {
                                    showingCreateSequence = true
                                }) {
                                    Label("Create Sequence", systemImage: "square.stack.3d.up.fill")
                                }
                                .accessibilityLabel("Create Sequence from Selected Skills")

                                Divider()
                            }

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
                AddSkillView(
                    routine: routine, sectionName: "Section \(section)", sectionNumber: section
                )
                .environmentObject(skillViewModel)
            }
        }
        .sheet(isPresented: $showingBulkAdd) {
            if let section = selectedSection {
                BulkAddSkillsView(
                    routine: routine, sectionName: "Section \(section)", sectionNumber: section
                )
                .environmentObject(skillViewModel)
            }
        }
        .sheet(isPresented: $showingCreateSequence) {
            let selectedSkillsArray = Array(selectedSkills).compactMap { objectID in
                viewContext.object(with: objectID) as? Skill
            }
            // Use the sectionName from the skills, not "Section X"
            let sectionName = selectedSkillsArray.first?.sectionName ?? "Unknown"
            CreateSequenceFromSkillsView(
                routine: routine,
                selectedSkills: selectedSkillsArray,
                sectionName: sectionName,
                sectionOrder: selectedSection ?? selectedSkillsArray.first?.sectionOrder ?? 1,
                onSequenceCreated: {
                    showingCreateSequence = false
                    selectedSkills.removeAll()
                },
                onCancel: {
                    showingCreateSequence = false
                }
            )
            .environmentObject(skillViewModel)
        }
        .sheet(isPresented: $showingEditSkill) {
            if let skill = skillToEdit {
                EditSkillView(skill: skill) {
                    skillToEdit = nil
                    showingEditSkill = false
                }
                .environmentObject(skillViewModel)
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

    // Check if selected skills can be used to create a sequence
    // Valid if: at least 2 skills, all are stunt/toss skills, all in same section, none are sequences or children
    private func canCreateSequence(from selectedObjectIDs: [NSManagedObjectID]) -> Bool {
        guard selectedObjectIDs.count >= 2 else { return false }

        let selectedSkillsArray = selectedObjectIDs.compactMap { objectID in
            viewContext.object(with: objectID) as? Skill
        }

        // Check all skills are valid
        guard selectedSkillsArray.count == selectedObjectIDs.count else { return false }

        // All must be stunt or toss skills
        let allAreStuntToss = selectedSkillsArray.allSatisfy { skill in
            skillViewModel.isStuntOrTossSkill(skill)
        }
        guard allAreStuntToss else { return false }

        // None can be sequences
        let noneAreSequences = selectedSkillsArray.allSatisfy { !$0.isSequence }
        guard noneAreSequences else { return false }

        // None can be children of sequences
        let noneAreChildren = selectedSkillsArray.allSatisfy { $0.parentSequence == nil }
        guard noneAreChildren else { return false }

        // All must be in the same section
        let firstSectionName = selectedSkillsArray.first?.sectionName
        let allSameSection = selectedSkillsArray.allSatisfy { $0.sectionName == firstSectionName }
        guard allSameSection else { return false }

        return true
    }

    private var headerView: some View {
        VStack(spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(headerTitleText)
                        .font(.headline)
                        .fontWeight(.semibold)

                    Text("\(skills.count) skills")
                        .font(.caption)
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
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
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
                        .font(.caption)
                        .foregroundColor(.accentColor)

                    Spacer()

                    Button("Select All") {
                        selectedSkills = Set(skills.map { $0.objectID })
                    }
                    .font(.caption)
                    .foregroundColor(.accentColor)
                }
            }
        }
        .padding()
    }

    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "star.circle")
                .font(.system(size: 64))
                .foregroundColor(.secondary.opacity(0.7))

            VStack(spacing: 8) {
                Text("No Skills Yet")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)

                Text("Add skills to build this section")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: 12) {
                Button("Add First Skill") {
                    showingAddSkill = true
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.regular)
                .accessibilityLabel("Add First Skill to Section")

                Button("Bulk Add Skills") {
                    showingBulkAdd = true
                }
                .buttonStyle(.bordered)
                .controlSize(.regular)
                .accessibilityLabel("Bulk Add Multiple Skills")
            }
        }
        .padding(.vertical, 48)
        .padding(.horizontal, 32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var skillsListView: some View {
        List {
            if !isRoutineFullySetup {
                SwiftUI.Section {
                    RoutineSetupGuideView(routine: routine, scoringEngine: scoringEngine)
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }
            }

            ForEach(skills, id: \Skill.objectID) { skill in
                // Check if this is a sequence - if so, show it with nested children
                if skill.isSequence {
                    SequenceRowView(
                        sequence: skill,
                        isSelected: selectedSkills.contains(skill.objectID),
                        isMultiSelectMode: isMultiSelectMode,
                        onTap: {
                            onSkillSelected(skill)
                        },
                        onToggleSelection: {
                            toggleSkillSelection(skill)
                        }
                    )
                    .environmentObject(skillViewModel)
                } else {
                    UnifiedSkillRowView(
                        skill: skill,
                        isSelected: selectedSkills.contains(skill.objectID),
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
                }
            }
            .onMove(perform: moveSkills)
        }
        .listStyle(.insetGrouped)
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
        if selectedSkills.contains(skill.objectID) {
            selectedSkills.remove(skill.objectID)
        } else {
            selectedSkills.insert(skill.objectID)
        }
    }

    private func moveSkills(from source: IndexSet, to destination: Int) {
        // This would handle reordering skills within the section
        // For now, we'll implement basic reordering
        var updatedSkills = skills
        updatedSkills.move(fromOffsets: source, toOffset: destination)

        // Update the order in Core Data if needed
        // This is a simplified implementation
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
