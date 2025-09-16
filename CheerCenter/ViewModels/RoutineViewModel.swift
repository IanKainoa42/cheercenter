import CoreData
import Foundation
import SwiftUI

@MainActor
class RoutineViewModel: ObservableObject {
    @Published var showingAddRoutine = false
    @Published var errorMessage: String?
    @Published var isLoading = false
    
    private let context = PersistenceController.shared.container.viewContext
    
    func addRoutine(to team: Team, sections: [String] = ["Opening"]) {
        // Check if team already has a routine (USASF rule: one routine per team)
        if team.value(forKey: "routine") != nil {
            errorMessage = "Team already has a routine"
            return
        }
        
        isLoading = true
        errorMessage = nil

        defer { isLoading = false }

        let routine = Routine(context: context)
        routine.id = UUID()
        routine.createdDate = Date()
        routine.team = team

        for (index, sectionName) in sections.enumerated() {
            createSection(for: routine, name: sectionName, order: Int16(index))
        }

        do {
            try context.save()
            showingAddRoutine = false
        } catch {
            errorMessage = "Failed to save routine: \(error.localizedDescription)"
        }
    }
    
    func deleteRoutine(_ routine: Routine) {
        isLoading = true
        errorMessage = nil

        defer { isLoading = false }

        context.delete(routine)

        do {
            try context.save()
        } catch {
            errorMessage = "Failed to delete routine: \(error.localizedDescription)"
        }
    }
    
    private func createSection(for routine: Routine, name: String, order: Int16) {
        let section = Section(context: context)
        section.id = UUID()
        section.name = name
        section.order = order
        section.routine = routine
    }
    
    func addSection(to routine: Routine, name: String) {
        isLoading = true
        errorMessage = nil

        defer { isLoading = false }

        let section = Section(context: context)
        section.id = UUID()
        section.name = name

        let sectionsCount = (routine.value(forKey: "sections") as? NSSet)?.count ?? 0
        section.order = Int16(sectionsCount)
        section.routine = routine

        do {
            try context.save()
        } catch {
            errorMessage = "Failed to add section: \(error.localizedDescription)"
        }
    }
    
    func deleteSection(_ section: Section) {
        isLoading = true
        errorMessage = nil

        defer { isLoading = false }

        context.delete(section)

        do {
            try context.save()
        } catch {
            errorMessage = "Failed to delete section: \(error.localizedDescription)"
        }
    }
    
    func reorderSections(from source: IndexSet, to destination: Int, in routine: Routine) {
        guard let sections = routine.value(forKey: "sections") as? NSSet else { return }
        
        // Sort sections by order to get the current order
        let sortedSections = sections.allObjects.compactMap { $0 as? Section }
            .sorted { 
                let order1 = $0.order
                let order2 = $1.order
                return order1 < order2
            }
        
        // Move the items
        var reorderedSections = sortedSections
        reorderedSections.move(fromOffsets: source, toOffset: destination)
        
        // Update the order values
        for (index, section) in reorderedSections.enumerated() {
            section.order = Int16(index)
        }
        
        do {
            try context.save()
        } catch {
            errorMessage = "Failed to reorder sections: \(error.localizedDescription)"
        }
    }
    
    // MARK: - Helper Methods
    
    func getRoutineTeam(_ routine: Routine) -> Team? {
        return routine.team
    }
    
    func getRoutineSections(_ routine: Routine) -> [Section] {
        guard let sections = routine.value(forKey: "sections") as? NSSet else { return [] }
        return sections.allObjects.compactMap { $0 as? Section }
    }
    
    func getSectionName(_ section: Section) -> String {
        return section.name ?? "Unknown Section"
    }
    
    func getSectionOrder(_ section: Section) -> Int {
        return Int(section.order)
    }
    
    // MARK: - Error Handling
    
    func clearError() {
        errorMessage = nil
    }
}
