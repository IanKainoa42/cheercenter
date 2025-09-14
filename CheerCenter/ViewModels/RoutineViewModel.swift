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
        
        context.perform { [weak self] in
            guard let self = self else { return }
            
            let routine = Routine(context: self.context)
            routine.id = UUID()
            routine.createdDate = Date()
            routine.team = team
            
            // Create sections based on selection
            for (index, sectionName) in sections.enumerated() {
                self.createSection(for: routine, name: sectionName, order: Int16(index))
            }
            
            do {
                try self.context.save()
                DispatchQueue.main.async {
                    self.isLoading = false
                    self.showingAddRoutine = false
                }
            } catch {
                DispatchQueue.main.async {
                    self.errorMessage = "Failed to save routine: \(error.localizedDescription)"
                    self.isLoading = false
                }
            }
        }
    }
    
    func deleteRoutine(_ routine: Routine) {
        isLoading = true
        errorMessage = nil
        
        context.perform { [weak self] in
            guard let self = self else { return }
            
            self.context.delete(routine)
            
            do {
                try self.context.save()
                DispatchQueue.main.async {
                    self.isLoading = false
                }
            } catch {
                DispatchQueue.main.async {
                    self.errorMessage = "Failed to delete routine: \(error.localizedDescription)"
                    self.isLoading = false
                }
            }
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
        
        context.perform { [weak self] in
            guard let self = self else { return }
            
            let section = Section(context: self.context)
            section.id = UUID()
            section.name = name
            
            let sectionsCount = (routine.value(forKey: "sections") as? NSSet)?.count ?? 0
            section.order = Int16(sectionsCount)
            section.routine = routine
            
            do {
                try self.context.save()
                DispatchQueue.main.async {
                    self.isLoading = false
                }
            } catch {
                DispatchQueue.main.async {
                    self.errorMessage = "Failed to add section: \(error.localizedDescription)"
                    self.isLoading = false
                }
            }
        }
    }
    
    func deleteSection(_ section: Section) {
        isLoading = true
        errorMessage = nil
        
        context.perform { [weak self] in
            guard let self = self else { return }
            
            self.context.delete(section)
            
            do {
                try self.context.save()
                DispatchQueue.main.async {
                    self.isLoading = false
                }
            } catch {
                DispatchQueue.main.async {
                    self.errorMessage = "Failed to delete section: \(error.localizedDescription)"
                    self.isLoading = false
                }
            }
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
