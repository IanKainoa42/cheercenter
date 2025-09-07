import CoreData
import Foundation

class StuntGroupViewModel: ObservableObject {
    @Published var showingAddStuntGroup = false
    @Published var newStuntGroupName = ""
    @Published var selectedFlyer: NSManagedObject?
    @Published var selectedSpotter: NSManagedObject?
    @Published var selectedMainBase: NSManagedObject?
    @Published var selectedSideBase: NSManagedObject?
    @Published var selectedFrontSpot: NSManagedObject?
    
    private let context = PersistenceController.shared.container.viewContext
    private var team: NSManagedObject?
    
    func setTeam(_ team: NSManagedObject) {
        self.team = team
    }
    
    func addStuntGroup() {
        guard !newStuntGroupName.isEmpty, let team = team else { return }
        
        let backgroundContext = PersistenceController.shared.container.newBackgroundContext()
        backgroundContext.perform {
            let stuntGroup = NSEntityDescription.insertNewObject(forEntityName: "StuntGroup", into: backgroundContext)
            stuntGroup.setValue(UUID(), forKey: "id")
            stuntGroup.setValue(self.newStuntGroupName, forKey: "name")
            stuntGroup.setValue(Date(), forKey: "createdDate")
            stuntGroup.setValue(backgroundContext.object(with: team.objectID), forKey: "team")
            
            // Set athlete positions if selected
            if let flyer = self.selectedFlyer {
                stuntGroup.setValue(backgroundContext.object(with: flyer.objectID), forKey: "flyer")
            }
            if let spotter = self.selectedSpotter {
                stuntGroup.setValue(backgroundContext.object(with: spotter.objectID), forKey: "spotter")
            }
            if let mainBase = self.selectedMainBase {
                stuntGroup.setValue(backgroundContext.object(with: mainBase.objectID), forKey: "mainBase")
            }
            if let sideBase = self.selectedSideBase {
                stuntGroup.setValue(backgroundContext.object(with: sideBase.objectID), forKey: "sideBase")
            }
            if let frontSpot = self.selectedFrontSpot {
                stuntGroup.setValue(backgroundContext.object(with: frontSpot.objectID), forKey: "frontSpot")
            }
            
            do {
                try backgroundContext.save()
                DispatchQueue.main.async {
                    self.resetForm()
                }
            } catch {
                print("Failed to save stunt group: \(error)")
            }
        }
    }
    
    func deleteStuntGroup(_ stuntGroup: NSManagedObject) {
        let backgroundContext = PersistenceController.shared.container.newBackgroundContext()
        backgroundContext.perform {
            let stuntGroupToDelete = backgroundContext.object(with: stuntGroup.objectID)
            backgroundContext.delete(stuntGroupToDelete)
            do {
                try backgroundContext.save()
            } catch {
                print("Failed to delete stunt group: \(error)")
            }
        }
    }
    
    func updateStuntGroup(_ stuntGroup: NSManagedObject, name: String, flyer: NSManagedObject?, spotter: NSManagedObject?, mainBase: NSManagedObject?, sideBase: NSManagedObject?, frontSpot: NSManagedObject?) {
        let backgroundContext = PersistenceController.shared.container.newBackgroundContext()
        backgroundContext.perform {
            let stuntGroupToUpdate = backgroundContext.object(with: stuntGroup.objectID)
            stuntGroupToUpdate.setValue(name, forKey: "name")
            
            // Update athlete positions
            if let flyer = flyer {
                stuntGroupToUpdate.setValue(backgroundContext.object(with: flyer.objectID), forKey: "flyer")
            } else {
                stuntGroupToUpdate.setValue(nil, forKey: "flyer")
            }
            
            if let spotter = spotter {
                stuntGroupToUpdate.setValue(backgroundContext.object(with: spotter.objectID), forKey: "spotter")
            } else {
                stuntGroupToUpdate.setValue(nil, forKey: "spotter")
            }
            
            if let mainBase = mainBase {
                stuntGroupToUpdate.setValue(backgroundContext.object(with: mainBase.objectID), forKey: "mainBase")
            } else {
                stuntGroupToUpdate.setValue(nil, forKey: "mainBase")
            }
            
            if let sideBase = sideBase {
                stuntGroupToUpdate.setValue(backgroundContext.object(with: sideBase.objectID), forKey: "sideBase")
            } else {
                stuntGroupToUpdate.setValue(nil, forKey: "sideBase")
            }
            
            if let frontSpot = frontSpot {
                stuntGroupToUpdate.setValue(backgroundContext.object(with: frontSpot.objectID), forKey: "frontSpot")
            } else {
                stuntGroupToUpdate.setValue(nil, forKey: "frontSpot")
            }
            
            do {
                try backgroundContext.save()
            } catch {
                print("Failed to update stunt group: \(error)")
            }
        }
    }
    
    private func resetForm() {
        newStuntGroupName = ""
        selectedFlyer = nil
        selectedSpotter = nil
        selectedMainBase = nil
        selectedSideBase = nil
        selectedFrontSpot = nil
        showingAddStuntGroup = false
    }
    
    func getStuntGroups(for team: NSManagedObject) -> [NSManagedObject] {
        let request: NSFetchRequest<NSManagedObject> = NSFetchRequest(entityName: "StuntGroup")
        request.predicate = NSPredicate(format: "team == %@", team)
        request.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
        
        do {
            return try context.fetch(request)
        } catch {
            print("Failed to fetch stunt groups: \(error)")
            return []
        }
    }
    
    func getAthletes(for team: NSManagedObject) -> [NSManagedObject] {
        let request: NSFetchRequest<NSManagedObject> = NSFetchRequest(entityName: "Athlete")
        request.predicate = NSPredicate(format: "team == %@", team)
        request.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
        
        do {
            return try context.fetch(request)
        } catch {
            print("Failed to fetch athletes: \(error)")
            return []
        }
    }
}
