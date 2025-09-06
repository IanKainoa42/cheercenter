import Foundation
import CoreData

class AthleteViewModel: ObservableObject {
    @Published var athletes: [Athlete] = []
    @Published var showingAddAthlete = false
    @Published var newAthleteName = ""
    
    private let context = CoreDataManager.shared.container.viewContext
    private var team: Team?
    
    func setTeam(_ team: Team) {
        self.team = team
        fetchAthletes()
    }
    
    func fetchAthletes() {
        guard let team = team else { return }
        
        let request: NSFetchRequest<Athlete> = Athlete.fetchRequest()
        request.predicate = NSPredicate(format: "team == %@", team)
        request.sortDescriptors = [NSSortDescriptor(keyPath: \Athlete.name, ascending: true)]
        
        do {
            athletes = try context.fetch(request)
        } catch {
            print("Failed to fetch athletes: \(error)")
        }
    }
    
    func addAthlete() {
        guard !newAthleteName.isEmpty, let team = team else { return }
        
        let athlete = Athlete(context: context, name: newAthleteName, team: team)
        CoreDataManager.shared.save()
        fetchAthletes()
        
        newAthleteName = ""
        showingAddAthlete = false
    }
    
    func deleteAthlete(_ athlete: Athlete) {
        CoreDataManager.shared.delete(athlete)
        fetchAthletes()
    }
}
