import CoreData
import Foundation

class AthleteViewModel: ObservableObject {
    @Published var showingAddAthlete = false
    @Published var newAthleteName = ""
    
    private let context = PersistenceController.shared.container.viewContext
    private let backgroundContext = PersistenceController.shared.container.newBackgroundContext()
    private var team: NSManagedObject?
    
    init() {
        // Configure background context for better performance
        backgroundContext.automaticallyMergesChangesFromParent = true
        backgroundContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }
    
    func setTeam(_ team: NSManagedObject) {
        self.team = team
    }
    
    func addAthlete() {
        guard !newAthleteName.isEmpty, let team = team else { return }
        
        backgroundContext.perform { [weak self] in
            guard let self = self else { return }
            
            let athlete = NSEntityDescription.insertNewObject(forEntityName: "Athlete", into: self.backgroundContext)
            athlete.setValue(UUID(), forKey: "id")
            athlete.setValue(self.newAthleteName, forKey: "name")
            athlete.setValue(self.backgroundContext.object(with: team.objectID), forKey: "team")
            
            do {
                try self.backgroundContext.save()
                DispatchQueue.main.async {
                    self.newAthleteName = ""
                    self.showingAddAthlete = false
                }
            } catch {
                print("Failed to save context: \(error)")
            }
        }
    }
    
    func deleteAthlete(_ athlete: NSManagedObject) {
        backgroundContext.perform { [weak self] in
            guard let self = self else { return }
            
            let athleteToDelete = self.backgroundContext.object(with: athlete.objectID)
            self.backgroundContext.delete(athleteToDelete)
            do {
                try self.backgroundContext.save()
            } catch {
                print("Failed to save context: \(error)")
            }
        }
    }
}
