import CoreData
import SwiftUI

/// Left sidebar showing sections with add/delete/drag-to-reorder functionality
struct SectionsSidebarView: View {
    let routine: Routine
    let sectionOrder: [Int16]
    let groupedSkills: [Int16: [Skill]]
    @Binding var selectedSection: Int16?
    let onSectionSelected: (Int16) -> Void

    @Environment(\.managedObjectContext) private var viewContext
    @State private var sectionToDelete: Int16?
    @State private var showingDeleteConfirmation = false

    var body: some View {
        VStack(spacing: 0) {
            // Header
            SectionsSidebarHeader(onAdd: addNewSection)

            Divider()

            // Sections list
            if sectionOrder.isEmpty {
                EmptyStateView(
                    systemImage: "rectangle.stack",
                    title: "No Sections",
                    message: "Add sections to organize your routine",
                    actionTitle: "Add First Section",
                    action: addNewSection
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(sectionOrder, id: \.self) { sectionNumber in
                        SectionRowView(
                            sectionNumber: sectionNumber,
                            sectionName: sectionName(for: sectionNumber),
                            skills: groupedSkills[sectionNumber] ?? [],
                            isSelected: selectedSection == sectionNumber,
                            onTap: {
                                onSectionSelected(sectionNumber)
                            },
                            onDelete: {
                                sectionToDelete = sectionNumber
                                showingDeleteConfirmation = true
                            },
                            onSkillDropped: { transferData in
                                moveSkillToSection(
                                    transferData: transferData, targetSection: sectionNumber)
                            }
                        )
                    }
                    .onMove(perform: moveSections)
                }
                .listStyle(.insetGrouped)
            }
        }
        .navigationTitle("Sections")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Delete Section", isPresented: $showingDeleteConfirmation) {
            Button("Cancel", role: .cancel) {
                sectionToDelete = nil
            }
            Button("Delete", role: .destructive) {
                if let sectionNumber = sectionToDelete {
                    deleteSection(sectionNumber)
                }
            }
        } message: {
            if let sectionNumber = sectionToDelete {
                let skillCount = groupedSkills[sectionNumber]?.count ?? 0
                if skillCount > 0 {
                    Text(
                        "This will delete Section \(sectionNumber) and all \(skillCount) skills in it. This action cannot be undone."
                    )
                } else {
                    Text("This will delete Section \(sectionNumber).")
                }
            }
        }
    }

    private func addNewSection() {
        // Create a new Section entity
        let newSectionNumber = Int16((sectionOrder.max() ?? 0) + 1)

        let newSection = Section(context: viewContext)
        newSection.id = UUID()
        newSection.name = "Section \(newSectionNumber)"
        newSection.order = newSectionNumber
        newSection.routine = routine

        do {
            try viewContext.save()

            // Post notification to trigger UI refresh
            NotificationCenter.default.post(
                name: .skillAssignmentChanged,
                object: nil
            )

            // Select the new section
            onSectionSelected(newSectionNumber)
        } catch {
            AppLogger.error(
                "Error adding new section: \(error.localizedDescription)", category: .ui)
        }
    }

    private func moveSections(from source: IndexSet, to destination: Int) {
        var updatedSections = sectionOrder
        updatedSections.move(fromOffsets: source, toOffset: destination)

        // Get Section entities for updating
        let sections = (routine.sections?.allObjects as? [Section] ?? [])

        // Create a dictionary mapping original orders to sections BEFORE modifying any orders
        // This prevents collisions when orders are modified during iteration
        let sectionsByOriginalOrder = Dictionary(
            uniqueKeysWithValues: sections.map { ($0.order, $0) })

        // Update section numbers to match new order
        for (index, sectionNumber) in updatedSections.enumerated() {
            let newOrder = Int16(index + 1)

            // Update Section entity order using the pre-computed dictionary
            if let section = sectionsByOriginalOrder[sectionNumber] {
                section.order = newOrder
            }

            // Update skill sectionOrders
            let skills = groupedSkills[sectionNumber] ?? []
            for skill in skills {
                skill.sectionOrder = newOrder
            }
        }

        // Save changes
        do {
            try viewContext.save()

            // Post notification to trigger UI refresh
            NotificationCenter.default.post(
                name: .skillAssignmentChanged,
                object: nil
            )
        } catch {
            AppLogger.coreData(
                "Error reordering sections: \(error.localizedDescription)", level: .error)
        }
    }

    private func renumberAllSections() {
        // Get all Section entities and sort by current order
        let sections = (routine.sections?.allObjects as? [Section] ?? []).sorted {
            $0.order < $1.order
        }

        // Get all skills from the routine
        let allSkills = routine.skills?.allObjects as? [Skill] ?? []

        // Group skills by their current section order
        let currentGroupedSkills = Dictionary(grouping: allSkills) { skill in
            skill.sectionOrder
        }

        // Get sorted section numbers from Section entities (preferred) or skills
        let sortedSections: [Int16]
        if !sections.isEmpty {
            sortedSections = sections.map { $0.order }
        } else {
            sortedSections = currentGroupedSkills.keys.sorted()
        }

        // Renumber sections sequentially starting from 1
        for (newIndex, oldSectionNumber) in sortedSections.enumerated() {
            let newOrder = Int16(newIndex + 1)

            // Update Section entity order
            if let section = sections.first(where: { $0.order == oldSectionNumber }) {
                section.order = newOrder
            }

            // Update skill sectionOrders
            let skills = currentGroupedSkills[oldSectionNumber] ?? []
            for skill in skills {
                skill.sectionOrder = newOrder
            }
        }

        // Save changes
        do {
            try viewContext.save()
        } catch {
            AppLogger.coreData(
                "Error renumbering sections: \(error.localizedDescription)", level: .error)
        }
    }

    private func deleteSection(_ sectionNumber: Int16) {
        // Prevent deleting Section 1 if it's the only section
        if sectionNumber == 1 && sectionOrder.count == 1 {
            // Section 1 must always exist - just clear its skills
            let skills = groupedSkills[sectionNumber] ?? []
            for skill in skills {
                viewContext.delete(skill)
            }
        } else {
            let skills = groupedSkills[sectionNumber] ?? []

            // Move skills to first section if there are other sections
            if sectionOrder.count > 1 {
                let firstSection = sectionOrder.first { $0 != sectionNumber } ?? 1
                for skill in skills {
                    skill.sectionOrder = firstSection
                }
            } else {
                // Delete skills if this is the only section
                for skill in skills {
                    viewContext.delete(skill)
                }
            }

            // Delete the Section entity itself
            if let sections = routine.sections?.allObjects as? [Section] {
                if let sectionToDelete = sections.first(where: { $0.order == sectionNumber }) {
                    viewContext.delete(sectionToDelete)
                }
            }
        }

        do {
            try viewContext.save()

            // Renumber all sections to be sequential (1, 2, 3...)
            renumberAllSections()

            // Post notification to trigger UI refresh
            NotificationCenter.default.post(
                name: .skillAssignmentChanged,
                object: nil
            )

            // Clear selection if we deleted the selected section
            if selectedSection == sectionNumber {
                selectedSection = nil
            }
        } catch {
            AppLogger.error("Error deleting section: \(error.localizedDescription)", category: .ui)
        }

        sectionToDelete = nil
    }

    /// Move a dropped skill to the target section
    private func moveSkillToSection(transferData: SkillTransferData, targetSection: Int16) {
        // Resolve the skill from its object ID URI
        guard
            let objectID = viewContext.persistentStoreCoordinator?.managedObjectID(
                forURIRepresentation: transferData.objectIDURI),
            let skill = try? viewContext.existingObject(with: objectID) as? Skill
        else {
            AppLogger.error("Failed to resolve skill from transfer data", category: .ui)
            return
        }

        // Skip if skill is already in the target section
        guard skill.sectionOrder != targetSection else { return }

        // Move the skill to the new section
        skill.sectionOrder = targetSection

        // Set displayOrder to end of the target section
        let targetSkills = groupedSkills[targetSection] ?? []
        // Optimization: Using .lazy avoids allocating an intermediate array before calculating the max
        let maxDisplayOrder = targetSkills.lazy.map { $0.displayOrder }.max() ?? -1
        skill.displayOrder = maxDisplayOrder + 1

        // Save changes
        do {
            try viewContext.save()
            NotificationCenter.default.post(name: .skillAssignmentChanged, object: nil)
        } catch {
            AppLogger.error(
                "Error moving skill to section: \(error.localizedDescription)", category: .ui)
        }
    }

    private func sectionName(for number: Int16) -> String {
        let sections = routine.sections?.allObjects as? [Section] ?? []
        if let section = sections.first(where: { $0.order == number }) {
            return section.name ?? "Section \(number)"
        }
        return "Section \(number)"
    }
}

// MARK: - Subviews moved to separate files under Views/RoutineEditor/SectionsSidebarView/
