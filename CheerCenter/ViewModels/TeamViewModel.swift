import Foundation
import CoreData

class TeamViewModel: ObservableObject {
    @Published var teams: [Team] = []
    @Published var showingAddTeam = false
    @Published var newTeamName = ""
    
    private let context = CoreDataManager.shared.container.viewContext
    
    init() {
        fetchTeams()
    }
    
    func fetchTeams() {
        let request: NSFetchRequest<Team> = Team.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \Team.createdDate, ascending: false)]
        
        do {
            teams = try context.fetch(request)
        } catch {
            print("Failed to fetch teams: \(error)")
        }
    }
    
    func addTeam() {
        guard !newTeamName.isEmpty else { return }
        
        let team = Team(context: context, name: newTeamName)
        CoreDataManager.shared.save()
        fetchTeams()
        
        newTeamName = ""
        showingAddTeam = false
    }
    
    func deleteTeam(_ team: Team) {
        CoreDataManager.shared.delete(team)
        fetchTeams()
    }
}
