import CoreData
import Foundation
import SwiftUI

@MainActor
class RoutineViewModel: ObservableObject {
    @Published var showingAddRoutine = false
    @Published var errorMessage: String?
    @Published var isLoading = false
    
    private let context = PersistenceController.shared.container.viewContext
    private let skillService = FlexibleSkillService()
    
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

        // Sections are now created implicitly when skills are added
        // Just create the routine with the specified sections ready for skills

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
    
    // MARK: - Section Management (now using metadata)
    
    func addSection(to routine: Routine, name: String) {
        // Sections are created implicitly when skills are added
        // This method exists for API compatibility
        skillService.createSection(named: name, in: routine)
    }
    
    func deleteSection(named sectionName: String, in routine: Routine) {
        skillService.deleteSection(named: sectionName, in: routine)
    }
    
    func reorderSections(in routine: Routine, newOrder: [String]) {
        skillService.reorderSections(in: routine, newOrder: newOrder)
    }
    
    // MARK: - Helper Methods
    
    func getRoutineTeam(_ routine: Routine) -> Team? {
        return routine.team
    }
    
    func getRoutineSections(_ routine: Routine) -> [String] {
        return skillService.getSectionNames(for: routine)
    }
    
    func getSkills(for sectionName: String, in routine: Routine) -> [Skill] {
        return skillService.getSkills(for: sectionName, in: routine)
    }
    
    // MARK: - Error Handling
    
    func clearError() {
        errorMessage = nil
    }
}
