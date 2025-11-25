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
                SectionsSidebarEmptyState(onAddFirstSection: addNewSection)
            } else {
                List {
                    ForEach(sectionOrder, id: \.self) { sectionNumber in
                        SectionRowView(
                            sectionNumber: sectionNumber,
                            skills: groupedSkills[sectionNumber] ?? [],
                            isSelected: selectedSection == sectionNumber,
                            onTap: {
                                onSectionSelected(sectionNumber)
                            },
                            onDelete: {
                                sectionToDelete = sectionNumber
                                showingDeleteConfirmation = true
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
        // Create an empty section without a placeholder skill
        // The section will be empty until the user adds skills to it
        // This prevents the automatic "New Skill" from appearing

        do {
            try viewContext.save()

            // Post notification to trigger UI refresh
            NotificationCenter.default.post(
                name: .skillAssignmentChanged,
                object: nil
            )

            // Select the new section
            onSectionSelected(Int16((sectionOrder.max() ?? 0) + 1))
        } catch {
            AppLogger.error(
                "Error adding new section: \(error.localizedDescription)", category: .ui)
        }
    }

    private func moveSections(from source: IndexSet, to destination: Int) {
        var updatedSections = sectionOrder
        updatedSections.move(fromOffsets: source, toOffset: destination)

        // Update section numbers to match new order
        for (index, sectionNumber) in updatedSections.enumerated() {
            let skills = groupedSkills[sectionNumber] ?? []
            for skill in skills {
                skill.sectionOrder = Int16(index + 1)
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
        // Get all skills from the routine
        let allSkills = routine.skills?.allObjects as? [Skill] ?? []

        // Group skills by their current section order
        let currentGroupedSkills = Dictionary(grouping: allSkills) { skill in
            skill.sectionOrder
        }

        // Get sorted section numbers
        let sortedSections = currentGroupedSkills.keys.sorted()

        // Renumber sections sequentially starting from 1
        for (newIndex, oldSectionNumber) in sortedSections.enumerated() {
            let skills = currentGroupedSkills[oldSectionNumber] ?? []
            for skill in skills {
                skill.sectionOrder = Int16(newIndex + 1)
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
            // Clear selection if we deleted the selected section
            if selectedSection == sectionNumber {
                selectedSection = nil
            }
        } catch {
            AppLogger.error("Error deleting section: \(error.localizedDescription)", category: .ui)
        }

        sectionToDelete = nil
    }
}

// MARK: - Subviews moved to separate files under Views/RoutineEditor/SectionsSidebarView/
