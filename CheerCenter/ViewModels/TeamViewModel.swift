import Foundation
import CoreData

class TeamViewModel: ObservableObject {
    @Published var showingAddTeam = false
    @Published var newTeamName = ""
    
    private let context = PersistenceController.shared.container.viewContext
    
    func addTeam() {
        guard !newTeamName.isEmpty else { return }
        
        let team = Team(context: context)
        team.id = UUID()
        team.name = newTeamName
        team.createdDate = Date()
        
        do {
            try context.save()
        } catch {
            print("Failed to save context: \(error)")
        }
        
        newTeamName = ""
        showingAddTeam = false
    }
    
    func deleteTeam(_ team: Team) {
        context.delete(team)
        do {
            try context.save()
        } catch {
            print("Failed to save context: \(error)")
        }
    }
}
