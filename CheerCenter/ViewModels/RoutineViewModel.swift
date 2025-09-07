import CoreData
import Foundation

class RoutineViewModel: ObservableObject {
    @Published var showingAddRoutine = false
    
    private let context = PersistenceController.shared.container.viewContext
    
    func addRoutine(to team: NSManagedObject, sections: [String] = ["Opening"]) {
        // Check if team already has a routine
        if team.value(forKey: "routine") != nil {
            print("Team already has a routine")
            return
        }
        
        let backgroundContext = PersistenceController.shared.container.newBackgroundContext()
        backgroundContext.perform {
            let routine = NSEntityDescription.insertNewObject(forEntityName: "Routine", into: backgroundContext)
            routine.setValue(UUID(), forKey: "id")
            routine.setValue(Date(), forKey: "createdDate")
            routine.setValue(backgroundContext.object(with: team.objectID), forKey: "team")
            
            // Create sections based on selection
            for (index, sectionName) in sections.enumerated() {
                self.createSection(for: routine, name: sectionName, order: Int16(index), context: backgroundContext)
            }
            
            do {
                try backgroundContext.save()
                DispatchQueue.main.async {
                    self.showingAddRoutine = false
                }
            } catch {
                print("Failed to save context: \(error)")
            }
        }
    }
    
    func deleteRoutine(_ routine: NSManagedObject) {
        context.delete(routine)
        do {
            try context.save()
        } catch {
            print("Failed to save context: \(error)")
        }
    }
    
    private func createSection(for routine: NSManagedObject, name: String, order: Int16, context: NSManagedObjectContext) {
        let section = NSEntityDescription.insertNewObject(forEntityName: "Section", into: context)
        section.setValue(UUID(), forKey: "id")
        section.setValue(name, forKey: "name")
        section.setValue(order, forKey: "order")
        section.setValue(routine, forKey: "routine")
    }
    
    func addSection(to routine: NSManagedObject, name: String) {
        let backgroundContext = PersistenceController.shared.container.newBackgroundContext()
        backgroundContext.perform {
            let section = NSEntityDescription.insertNewObject(forEntityName: "Section", into: backgroundContext)
            section.setValue(UUID(), forKey: "id")
            section.setValue(name, forKey: "name")
            section.setValue(Int16((routine.value(forKey: "sections") as? Set<NSManagedObject>)?.count ?? 0), forKey: "order")
            section.setValue(backgroundContext.object(with: routine.objectID), forKey: "routine")
            
            do {
                try backgroundContext.save()
            } catch {
                print("Failed to save context: \(error)")
            }
        }
    }
    
    func deleteSection(_ section: NSManagedObject) {
        let backgroundContext = PersistenceController.shared.container.newBackgroundContext()
        backgroundContext.perform {
            let sectionToDelete = backgroundContext.object(with: section.objectID)
            backgroundContext.delete(sectionToDelete)
            do {
                try backgroundContext.save()
            } catch {
                print("Failed to save context: \(error)")
            }
        }
    }
}
