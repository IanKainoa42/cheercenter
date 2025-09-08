import CoreData
import Foundation

class RoutineViewModel: ObservableObject {
    @Published var showingAddRoutine = false
    
    private let context: NSManagedObjectContext
    private let backgroundContext: NSManagedObjectContext
    
    init() {
        self.context = PersistenceController.shared.container.viewContext
        self.backgroundContext = PersistenceController.shared.container.newBackgroundContext()
        // Configure background context for better performance
        backgroundContext.automaticallyMergesChangesFromParent = true
        backgroundContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }
    
    func addRoutine(to team: NSManagedObject, sections: [String] = ["Opening"]) {
        // Check if team already has a routine
        if team.value(forKey: "routine") != nil {
            print("Team already has a routine")
            return
        }
        
        backgroundContext.perform { [weak self] in
            guard let self = self else { return }
            
            let routine = NSEntityDescription.insertNewObject(forEntityName: "Routine", into: self.backgroundContext)
            routine.setValue(UUID(), forKey: "id")
            routine.setValue(Date(), forKey: "createdDate")
            routine.setValue(self.backgroundContext.object(with: team.objectID), forKey: "team")
            
            // Create sections based on selection
            for (index, sectionName) in sections.enumerated() {
                self.createSection(for: routine, name: sectionName, order: Int16(index), context: self.backgroundContext)
            }
            
            do {
                try self.backgroundContext.save()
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
        backgroundContext.perform { [weak self] in
            guard let self = self else { return }
            
            let section = NSEntityDescription.insertNewObject(forEntityName: "Section", into: self.backgroundContext)
            section.setValue(UUID(), forKey: "id")
            section.setValue(name, forKey: "name")
            section.setValue(Int16((routine.value(forKey: "sections") as? Set<NSManagedObject>)?.count ?? 0), forKey: "order")
            section.setValue(self.backgroundContext.object(with: routine.objectID), forKey: "routine")
            
            do {
                try self.backgroundContext.save()
            } catch {
                print("Failed to save context: \(error)")
            }
        }
    }
    
    func deleteSection(_ section: NSManagedObject) {
        backgroundContext.perform { [weak self] in
            guard let self = self else { return }
            
            let sectionToDelete = self.backgroundContext.object(with: section.objectID)
            self.backgroundContext.delete(sectionToDelete)
            do {
                try self.backgroundContext.save()
            } catch {
                print("Failed to save context: \(error)")
            }
        }
    }
}
