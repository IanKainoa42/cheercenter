import CoreData
import Foundation

class AthleteViewModel: ObservableObject {
    @Published var showingAddAthlete = false
    @Published var newAthleteName = ""
    
    private let context = PersistenceController.shared.container.viewContext
    private var team: NSManagedObject?
    
    func setTeam(_ team: NSManagedObject) {
        self.team = team
    }
    
    func addAthlete() {
        guard !newAthleteName.isEmpty, let team = team else { return }
        
        let backgroundContext = PersistenceController.shared.container.newBackgroundContext()
        backgroundContext.perform {
            let athlete = NSEntityDescription.insertNewObject(forEntityName: "Athlete", into: backgroundContext)
            athlete.setValue(UUID(), forKey: "id")
            athlete.setValue(self.newAthleteName, forKey: "name")
            athlete.setValue(backgroundContext.object(with: team.objectID), forKey: "team")
            
            do {
                try backgroundContext.save()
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
        let backgroundContext = PersistenceController.shared.container.newBackgroundContext()
        backgroundContext.perform {
            let athleteToDelete = backgroundContext.object(with: athlete.objectID)
            backgroundContext.delete(athleteToDelete)
            do {
                try backgroundContext.save()
            } catch {
                print("Failed to save context: \(error)")
            }
        }
    }
}
