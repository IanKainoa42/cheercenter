import CoreData
import Foundation

class AthleteViewModel: ObservableObject {
    @Published var showingAddAthlete = false
    @Published var newAthleteName = ""
    
    private let context = PersistenceController.shared.container.viewContext
    private var team: Team?
    
    func setTeam(_ team: Team) {
        self.team = team
    }
    
    func addAthlete() {
        guard !newAthleteName.isEmpty, let team = team else { return }
        
        let athlete = Athlete(context: context)
        athlete.id = UUID()
        athlete.name = newAthleteName
        athlete.team = team
        
        do {
            try context.save()
            newAthleteName = ""
            showingAddAthlete = false
        } catch {
            print("Failed to save athlete: \(error)")
        }
    }
    
    func deleteAthlete(_ athlete: Athlete) {
        context.delete(athlete)
        do {
            try context.save()
        } catch {
            print("Failed to delete athlete: \(error)")
        }
    }
}
