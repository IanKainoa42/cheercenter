import CoreData
import Foundation
import SwiftUI

@MainActor
class RoutineViewModel: BaseViewModelImpl {
    @Published var showingAddRoutine = false
    
    private let skillService = FlexibleSkillService()
    
    func addRoutine(to team: Team, sections: [String] = ["Opening"]) async {
        // Check if team already has a routine (USASF rule: one routine per team)
        if team.value(forKey: "routine") != nil {
            setError("Team already has a routine")
            return
        }
        
        await performCoreDataOperationAndSave(
            operation: { context in
                let routine = Routine(context: context)
                routine.id = UUID()
                routine.createdDate = Date()
                routine.team = context.object(with: team.objectID) as? Team

                // Sections are now created implicitly when skills are added
                // Just create the routine with the specified sections ready for skills
                return routine
            },
            onSuccess: { _ in
                self.showingAddRoutine = false
            }
        )
    }
    
    func deleteRoutine(_ routine: Routine) async {
        await performCoreDataOperationAndSave(
            operation: { context in
                let routineInContext = context.object(with: routine.objectID)
                context.delete(routineInContext)
                return ()
            }
        )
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
    
    // MARK: - Form Management
    
    override func resetForm() {
        super.resetForm()
        showingAddRoutine = false
    }
}
