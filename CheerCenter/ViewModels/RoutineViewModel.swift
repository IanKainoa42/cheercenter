import CoreData
import Foundation
import SwiftUI

class RoutineViewModel: ObservableObject {
    @Published var showingAddRoutine = false
    
    private let context = PersistenceController.shared.container.viewContext
    
    func addRoutine(to team: Team, sections: [String] = ["Opening"]) {
        // Check if team already has a routine (USASF rule: one routine per team)
        if team.routine != nil {
            print("Team already has a routine")
            return
        }
        
        let routine = Routine(context: context)
        routine.id = UUID()
        routine.createdDate = Date()
        routine.team = team
        
        // Create sections based on selection
        for (index, sectionName) in sections.enumerated() {
            createSection(for: routine, name: sectionName, order: Int16(index))
        }
        
        do {
            try context.save()
            showingAddRoutine = false
        } catch {
            print("Failed to save routine: \(error)")
        }
    }
    
    func deleteRoutine(_ routine: Routine) {
        context.delete(routine)
        do {
            try context.save()
        } catch {
            print("Failed to delete routine: \(error)")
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
        let section = Section(context: context)
        section.id = UUID()
        section.name = name
        section.order = Int16(routine.sections?.count ?? 0)
        section.routine = routine
        
        do {
            try context.save()
        } catch {
            print("Failed to add section: \(error)")
        }
    }
    
    func deleteSection(_ section: Section) {
        context.delete(section)
        do {
            try context.save()
        } catch {
            print("Failed to delete section: \(error)")
        }
    }
    
    func reorderSections(from source: IndexSet, to destination: Int, in routine: Routine) {
        guard let sections = routine.sections?.allObjects as? [Section] else { return }
        
        // Sort sections by order to get the current order
        let sortedSections = sections.sorted { $0.order < $1.order }
        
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
            print("Failed to reorder sections: \(error)")
        }
    }
}
