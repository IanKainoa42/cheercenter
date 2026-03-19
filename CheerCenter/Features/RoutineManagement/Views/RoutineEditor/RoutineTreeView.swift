//
//  RoutineTreeView.swift
//  CheerCenter
//
//  A tree/folder directory view for displaying routine sections and skills
//

import CoreData
import SwiftUI

/// Tree view component that displays routine as a hierarchical folder structure
struct RoutineTreeView: View {
    let routine: Routine
    let sectionOrder: [Int16]
    let groupedSkills: [Int16: [Skill]]
    @Binding var expandedSections: Set<Int16>
    @Binding var selectedSkills: Set<Skill>
    @Binding var isMultiSelectMode: Bool

    // Scoring engine for setup guide
    @ObservedObject var scoringEngine: RoutineScoringEngine
    let isRoutineFullySetup: Bool

    // Callbacks
    let onSkillSelected: (Skill) -> Void
    let onBulkAction: (BulkAction) -> Void

    @EnvironmentObject var skillViewModel: SkillViewModel
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.managedObjectContext) private var viewContext

    // Skill action sheet states
    @State private var skillToEdit: Skill?
    @State private var showingEditSkill = false
    @State private var skillToAssign: Skill?
    @State private var showingAssignSkill = false
    @State private var skillToReplace: Skill?
    @State private var showingReplaceSkill = false
    @State private var skillToDelete: Skill?
    @State private var showingDeleteConfirmation = false

    var body: some View {
        List {
            // Tree structure with sections as folders
            ForEach(sectionOrder, id: \.self) { sectionNumber in

                TreeSectionView(
                    sectionNumber: sectionNumber,
                    skills: groupedSkills[sectionNumber] ?? [],
                    isExpanded: expandedSections.contains(sectionNumber),
                    selectedSkills: $selectedSkills,
                    isMultiSelectMode: isMultiSelectMode,
                    onToggleExpanded: {
                        toggleSection(sectionNumber)
                    },
                    onSkillSelected: onSkillSelected,
                    onSkillEdit: { skill in
                        skillToEdit = skill
                        showingEditSkill = true
                    },
                    onSkillDelete: { skill in
                        skillToDelete = skill
                        showingDeleteConfirmation = true
                    },
                    onSkillReplace: { skill in
                        skillToReplace = skill
                        showingReplaceSkill = true
                    },
                    onSkillAssign: { skill in
                        skillToAssign = skill
                        showingAssignSkill = true
                    },
                    onSkillDuplicate: { skill in
                        duplicateSkill(skill)
                    },
                    onSkillDropped: { transferData in
                        moveSkillToSection(transferData: transferData, targetSection: sectionNumber)
                    }
                )
                .environmentObject(skillViewModel)
            }

            // Add Section button
            Button(action: addNewSection) {
                HStack(spacing: 12) {
                    Image(systemName: "plus.circle.fill")
                        .font(.body)
                        .foregroundColor(.accentColor)

                    Text("Add Section")
                        .font(.headline)
                        .foregroundColor(.accentColor)

                    Spacer()
                }
                .padding(.vertical, 8)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Add New Section")
        }
        .listStyle(.insetGrouped)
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

    private func addNewSection() {
        let newSectionNumber = Int16((sectionOrder.max() ?? 0) + 1)

        let newSection = Section(context: viewContext)
        newSection.id = UUID()
        newSection.name = "Section \(newSectionNumber)"
        newSection.order = newSectionNumber
        newSection.routine = routine

        do {
            try viewContext.save()
            NotificationCenter.default.post(name: .skillAssignmentChanged, object: nil)
            expandedSections.insert(newSectionNumber)
        } catch {
            AppLogger.error("Error adding new section: \(error.localizedDescription)", category: .ui)
        }
    }

    private func toggleSection(_ sectionNumber: Int16) {
        withAnimation(.easeInOut(duration: 0.2)) {
            if expandedSections.contains(sectionNumber) {
                expandedSections.remove(sectionNumber)
            } else {
                expandedSections.insert(sectionNumber)
            }
        }
    }

    private func deleteSkill(_ skill: Skill) {
        skillViewModel.deleteSkill(skill, context: viewContext)
        do {
            try viewContext.save()
            NotificationCenter.default.post(name: .skillAssignmentChanged, object: nil)
        } catch {
            AppLogger.error("Error deleting skill: \(error.localizedDescription)", category: .ui)
        }
    }

    private func duplicateSkill(_ skill: Skill) {
        let skillService = SkillManagementService(context: viewContext)
        let duplicateName = "\(skill.name ?? "Skill") (Copy)"

        if skill.isSequence, let sequenceSkills = skill.sequenceSkills {
            guard let routine = skill.routine else { return }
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
            guard let routine = skill.routine else { return }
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

    private func moveSkillToSection(transferData: SkillTransferData, targetSection: Int16) {
        guard
            let objectID = viewContext.persistentStoreCoordinator?.managedObjectID(
                forURIRepresentation: transferData.objectIDURI),
            let skill = try? viewContext.existingObject(with: objectID) as? Skill
        else {
            AppLogger.error("Failed to resolve skill from transfer data", category: .ui)
            return
        }

        guard skill.sectionOrder != targetSection else { return }

        skill.sectionOrder = targetSection
        let targetSkills = groupedSkills[targetSection] ?? []
        // Optimization: Using .lazy avoids allocating an intermediate array before calculating the max
        let maxDisplayOrder = targetSkills.lazy.map { $0.displayOrder }.max() ?? -1
        skill.displayOrder = maxDisplayOrder + 1

        do {
            try viewContext.save()
            NotificationCenter.default.post(name: .skillAssignmentChanged, object: nil)
        } catch {
            AppLogger.error(
                "Error moving skill to section: \(error.localizedDescription)", category: .ui)
        }
    }
}

// MARK: - Tree Section View (Folder)

/// A collapsible section that looks like a folder in a file tree
struct TreeSectionView: View {
    let sectionNumber: Int16
    let skills: [Skill]
    let isExpanded: Bool
    @Binding var selectedSkills: Set<Skill>
    let isMultiSelectMode: Bool
    let onToggleExpanded: () -> Void
    let onSkillSelected: (Skill) -> Void
    let onSkillEdit: (Skill) -> Void
    let onSkillDelete: (Skill) -> Void
    let onSkillReplace: (Skill) -> Void
    let onSkillAssign: (Skill) -> Void
    let onSkillDuplicate: (Skill) -> Void
    let onSkillDropped: (SkillTransferData) -> Void

    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.managedObjectContext) private var viewContext
    @State private var isDropTargeted = false
    private var sectionTitle: String {
        let baseTitle = "Section \(sectionNumber)"
        guard let categoryName = sectionCategoryName else { return baseTitle }
        let displayName = categoryName.replacingOccurrences(of: "/", with: " & ")
        return "\(baseTitle) - \(displayName)"
    }

    private var sectionCategoryName: String? {
        let categoryNames = skills.compactMap {
            $0.category?.name?.trimmingCharacters(in: .whitespacesAndNewlines)
        }.filter { !$0.isEmpty }

        if let commonCategory = mostCommonValue(in: categoryNames) {
            return commonCategory
        }

        let sectionNames = skills.compactMap {
            $0.sectionName?.trimmingCharacters(in: .whitespacesAndNewlines)
        }.filter { !$0.isEmpty }

        return derivedCategoryName(from: sectionNames)
    }

    var body: some View {
        SwiftUI.Section {
            // Section header (folder row)
            Button(action: onToggleExpanded) {
                HStack(spacing: 12) {
                    // Chevron indicator
                    Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .frame(width: 12)

                    // Folder icon
                    Image(systemName: isExpanded ? "folder.fill.badge.minus" : "folder.fill")
                        .font(.body)
                        .foregroundColor(isDropTargeted ? .green : .accentColor)

                    // Section name
                    Text(sectionTitle)
                        .font(.headline)
                        .foregroundColor(.primary)

                    Spacer()

                    // Skill count badge
                    Text("\(skills.count)")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.secondary))
                }
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                        .fill(isDropTargeted ? Color.green.opacity(0.15) : Color.clear)
                )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("section_\(sectionNumber)_toggle")
            .accessibilityLabel("\(sectionTitle), \(skills.count) skills")
            .accessibilityHint(isExpanded ? "Double tap to collapse" : "Double tap to expand")
            .dropDestination(for: SkillTransferData.self) { items, _ in
                guard let transferData = items.first else { return false }
                onSkillDropped(transferData)
                return true
            } isTargeted: { targeted in
                withAnimation(.easeInOut(duration: 0.15)) {
                    isDropTargeted = targeted
                }
            }

            // Nested skills (only when expanded)
            if isExpanded {
                ForEach(skills, id: \.objectID) { skill in
                    TreeSkillRowView(
                        skill: skill,
                        isSelected: selectedSkills.contains(skill),
                        isMultiSelectMode: isMultiSelectMode,
                        onTap: {
                            if isMultiSelectMode {
                                toggleSkillSelection(skill)
                            } else {
                                onSkillSelected(skill)
                            }
                        },
                        onToggleSelection: {
                            toggleSkillSelection(skill)
                        },
                        onEdit: onSkillEdit,
                        onDelete: onSkillDelete,
                        onReplace: onSkillReplace,
                        onAssign: onSkillAssign,
                        onDuplicate: onSkillDuplicate
                    )
                    .environmentObject(skillViewModel)
                    .draggable(skill.transferData)
                }
                .onMove(perform: moveSkills)
            }
        }
    }

    private func mostCommonValue(in values: [String]) -> String? {
        guard !values.isEmpty else { return nil }
        var counts: [String: Int] = [:]
        for value in values {
            counts[value, default: 0] += 1
        }
        return counts.max { $0.value < $1.value }?.key
    }

    private func derivedCategoryName(from sectionNames: [String]) -> String? {
        guard let sectionName = sectionNames.first else { return nil }
        let lower = sectionName.lowercased()
        if lower.contains("stunt") { return "Stunts" }
        if lower.contains("pyramid") { return "Pyramid" }
        if lower.contains("toss") { return "Tosses" }
        if lower.contains("jump") { return "Jumps" }
        if lower.contains("standing") { return "Standing Tumbling" }
        if lower.contains("running") { return "Running Tumbling" }
        if lower.contains("tumbling") { return "Tumbling" }
        if lower.contains("combination") { return "Combinations & Other" }
        return nil
    }

    private func toggleSkillSelection(_ skill: Skill) {
        if selectedSkills.contains(skill) {
            selectedSkills.remove(skill)
        } else {
            selectedSkills.insert(skill)
        }
    }

    private func moveSkills(from source: IndexSet, to destination: Int) {
        var updatedSkills = skills
        updatedSkills.move(fromOffsets: source, toOffset: destination)

        for (index, skill) in updatedSkills.enumerated() {
            skill.displayOrder = Int16(index)
        }

        do {
            try viewContext.save()
            NotificationCenter.default.post(name: .skillAssignmentChanged, object: nil)
        } catch {
            AppLogger.error("Error moving skills: \(error.localizedDescription)", category: .ui)
        }
    }
}

// MARK: - Tree Skill Row View

/// A skill row styled for the tree view with indentation
struct TreeSkillRowView: View {
    @ObservedObject var skill: Skill
    let isSelected: Bool
    let isMultiSelectMode: Bool
    let onTap: () -> Void
    let onToggleSelection: () -> Void
    let onEdit: (Skill) -> Void
    let onDelete: (Skill) -> Void
    let onReplace: (Skill) -> Void
    let onAssign: (Skill) -> Void
    let onDuplicate: (Skill) -> Void

    @EnvironmentObject var skillViewModel: SkillViewModel
    @State private var isSequenceExpanded = false

    private var childSkills: [Skill] {
        if let childSkillsSet = skill.childSkills as? Set<Skill> {
            return Array(childSkillsSet).sorted { ($0.name ?? "") < ($1.name ?? "") }
        }
        return []
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Main skill row
            HStack(spacing: 10) {
                // Tree connector line
                HStack(spacing: 0) {
                    Rectangle()
                        .fill(Color.secondary.opacity(0.3))
                        .frame(width: 1, height: 20)
                    Rectangle()
                        .fill(Color.secondary.opacity(0.3))
                        .frame(width: 12, height: 1)
                }
                .frame(width: 20)

                // Multi-select checkbox
                if isMultiSelectMode {
                    Button(action: {
                        onToggleSelection()
                    }) {
                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                            .font(.body)
                            .foregroundColor(isSelected ? .accentColor : .gray)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(isSelected ? "Deselect \(skill.name ?? "Skill")" : "Select \(skill.name ?? "Skill")")
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
                }

                // Sequence expand/collapse or skill icon
                if skill.isSequence {
                    Button(action: {
                        withAnimation {
                            isSequenceExpanded.toggle()
                        }
                    }) {
                        Image(systemName: isSequenceExpanded ? "chevron.down" : "chevron.right")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                            .frame(width: 16)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(isSequenceExpanded ? "Collapse \(skill.name ?? "sequence")" : "Expand \(skill.name ?? "sequence")")
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())

                    Image(systemName: "square.stack.3d.up.fill")
                        .font(.caption)
                        .foregroundColor(AppConfiguration.Colors.primary)
                } else {
                    // Document/file icon for regular skills
                    Image(systemName: "doc.fill")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.leading, 16)  // Offset to align with sequence chevrons
                }

                // Skill info
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(skill.name ?? "Unnamed Skill")
                            .font(.subheadline)
                            .foregroundColor(.primary)
                            .lineLimit(1)

                        if let type = skillType {
                            Text(type)
                                .font(.caption2)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(Color.secondary.opacity(0.2)))
                                .foregroundColor(.secondary)
                        }
                    }

                    HStack(spacing: 6) {
                        DifficultyBadge(difficulty: skill.difficulty ?? "Unknown")

                        Text(assignmentText)
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }

                Spacer()
            }
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                    .fill(isSelected ? Color.accentColor.opacity(0.1) : Color.clear)
            )
            .contentShape(Rectangle())
            .onTapGesture {
                onTap()
            }
            .contextMenu {
                skillContextMenu
            }

            // Nested sequence children
            if skill.isSequence && isSequenceExpanded && !childSkills.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(childSkills, id: \.objectID) { childSkill in
                        HStack(spacing: 8) {
                            // Deeper indent for child skills
                            Spacer().frame(width: 32)

                            HStack(spacing: 0) {
                                Rectangle()
                                    .fill(Color.secondary.opacity(0.2))
                                    .frame(width: 1, height: 16)
                                Rectangle()
                                    .fill(Color.secondary.opacity(0.2))
                                    .frame(width: 8, height: 1)
                            }

                            Image(systemName: "doc.text")
                                .font(.caption2)
                                .foregroundColor(.secondary.opacity(0.7))

                            Text(childSkill.name ?? "Unnamed")
                                .font(.caption)
                                .foregroundColor(.primary)

                            Spacer()

                            Text(childSkill.difficulty ?? "")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                }
                .padding(.leading, 20)
            }
        }
    }

    private var skillType: String? {
        if let categoryName = skill.category?.name {
            return categoryName.replacingOccurrences(of: "/", with: " & ")
        }
        if let sectionName = skill.sectionName {
            let lower = sectionName.lowercased()
            if lower.contains("stunt") { return "Stunts" }
            if lower.contains("pyramid") { return "Pyramid" }
            if lower.contains("toss") { return "Tosses" }
            if lower.contains("jump") { return "Jumps" }
            if lower.contains("standing") { return "Standing" }
            if lower.contains("running") { return "Running" }
            if lower.contains("tumbling") { return "Tumbling" }
        }
        return nil
    }

    private var assignmentText: String {
        if skillViewModel.isStuntOrTossSkill(skill) {
            if let stuntGroups = skill.stuntGroups as? Set<StuntGroup>, !stuntGroups.isEmpty {
                return "\(stuntGroups.count) groups"
            }
            return "No groups"
        } else {
            let count = skill.athletes?.count ?? 0
            if count == 0 { return "Unassigned" }
            return "\(count) athlete\(count == 1 ? "" : "s")"
        }
    }

    @ViewBuilder
    private var skillContextMenu: some View {
        Button(action: { onEdit(skill) }) {
            Label("Edit Skill", systemImage: "pencil")
        }

        Button(action: { onAssign(skill) }) {
            let isStunt = skillViewModel.isStuntOrTossSkill(skill)
            let hasAssignments = isStunt ? !(skill.stuntGroups?.allObjects.isEmpty ?? true) : !(skill.athletes?.allObjects.isEmpty ?? true)

            Label(
                isStunt
                    ? (hasAssignments ? "Modify Groups" : "Assign Groups")
                    : (hasAssignments ? "Modify Athletes" : "Assign Athletes"),
                systemImage: isStunt ? "person.3.fill" : "person.fill"
            )
        }

        Button(action: { onReplace(skill) }) {
            Label("Replace Skill", systemImage: "arrow.triangle.2.circlepath")
        }

        Button(action: { onDuplicate(skill) }) {
            Label("Duplicate Skill", systemImage: "doc.on.doc")
        }

        Divider()

        Button(role: .destructive, action: { onDelete(skill) }) {
            Label("Delete Skill", systemImage: "trash")
        }
    }
}
