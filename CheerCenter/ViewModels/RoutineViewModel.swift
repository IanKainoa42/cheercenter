import Foundation
import CoreData

class RoutineViewModel: ObservableObject {
    @Published var showingAddRoutine = false
    
    private let context = PersistenceController.shared.container.viewContext
    
    func addRoutine(to team: Team) {
        // Check if team already has a routine
        if team.routine != nil {
            print("Team already has a routine")
            return
        }
        
        let routine = Routine(context: context)
        routine.id = UUID()
        routine.createdDate = Date()
        routine.team = team
        
        // Create only the opening section to start
        createOpeningSection(for: routine)
        
        do {
            try context.save()
        } catch {
            print("Failed to save context: \(error)")
        }
        
        showingAddRoutine = false
    }
    
    func deleteRoutine(_ routine: Routine) {
        context.delete(routine)
        do {
            try context.save()
        } catch {
            print("Failed to save context: \(error)")
        }
    }
    
    private func createOpeningSection(for routine: Routine) {
        let section = Section(context: context)
        section.id = UUID()
        section.name = "Opening"
        section.order = 0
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
            print("Failed to save context: \(error)")
        }
    }
    
    func deleteSection(_ section: Section) {
        context.delete(section)
        do {
            try context.save()
        } catch {
            print("Failed to save context: \(error)")
        }
    }
}
