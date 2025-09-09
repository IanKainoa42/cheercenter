import CoreData

class TeamViewModel: ObservableObject {
    @Published var showingAddTeam = false
    @Published var showingEditTeam = false
    @Published var newTeamName = ""
    @Published var selectedLevel = 1
    @Published var editingTeam: Team?
    
    private let context = PersistenceController.shared.container.viewContext
    
    let availableLevels = Array(1...7)
    
    func addTeam() {
        guard !newTeamName.isEmpty else { return }
        
        let team = Team(context: context)
        team.id = UUID()
        team.name = newTeamName
        team.level = Int16(selectedLevel)
        team.createdDate = Date()
        
        do {
            try context.save()
        } catch {
            print("Failed to save context: \(error)")
        }
        
        resetForm()
    }
    
    func deleteTeam(_ team: Team) {
        context.delete(team)
        do {
            try context.save()
        } catch {
            print("Failed to save context: \(error)")
        }
    }
    
    func editTeam(_ team: Team) {
        editingTeam = team
        newTeamName = team.name ?? ""
        selectedLevel = Int(team.level)
        showingEditTeam = true
    }
    
    func updateTeam() {
        guard let team = editingTeam, !newTeamName.isEmpty else { return }
        
        team.name = newTeamName
        team.level = Int16(selectedLevel)
        
        do {
            try context.save()
            resetForm()
        } catch {
            print("Failed to update team: \(error)")
        }
    }
    
    private func resetForm() {
        newTeamName = ""
        selectedLevel = 1
        editingTeam = nil
        showingAddTeam = false
        showingEditTeam = false
    }
}
