import CoreData
import SwiftUI
import Foundation

@MainActor
class TeamViewModel: ObservableObject {
    @Published var showingAddTeam = false
    @Published var showingEditTeam = false
    @Published var newTeamName = ""
    @Published var selectedLevel = 1
    @Published var editingTeam: Team?
    @Published var errorMessage: String?
    @Published var isLoading = false

    private let context = PersistenceController.shared.container.viewContext

    let availableLevels = Array(1...7)

    private var trimmedTeamName: String {
        newTeamName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var canSubmitTeam: Bool {
        !trimmedTeamName.isEmpty && availableLevels.contains(selectedLevel) && !isLoading
    }

    func prepareForAddTeam() {
        editingTeam = nil
        newTeamName = ""
        selectedLevel = availableLevels.first ?? 1
        errorMessage = nil
        isLoading = false
    }

    func addTeam() {
        let name = trimmedTeamName

        guard !name.isEmpty else {
            errorMessage = "Team name cannot be empty"
            return
        }

        guard availableLevels.contains(selectedLevel) else {
            errorMessage = "Team level must be between 1 and 7"
            return
        }

        isLoading = true
        errorMessage = nil

        context.perform { [weak self] in
            guard let self = self else { return }

            let team = Team(context: self.context)
            team.id = UUID()
            team.name = name
            team.level = Int16(self.selectedLevel)
            team.createdDate = Date()

            do {
                try self.context.save()
                DispatchQueue.main.async {
                    self.isLoading = false
                    self.resetForm()
                }
            } catch {
                DispatchQueue.main.async {
                    self.errorMessage = "Failed to save team: \(error.localizedDescription)"
                    self.isLoading = false
                }
            }
        }
    }
    
    func deleteTeam(_ team: Team) {
        isLoading = true
        errorMessage = nil
        
        context.perform { [weak self] in
            guard let self = self else { return }
            
            self.context.delete(team)
            
            do {
                try self.context.save()
                DispatchQueue.main.async {
                    self.isLoading = false
                }
            } catch {
                DispatchQueue.main.async {
                    self.errorMessage = "Failed to delete team: \(error.localizedDescription)"
                    self.isLoading = false
                }
            }
        }
    }
    
    func editTeam(_ team: Team) {
        editingTeam = team
        newTeamName = team.name ?? ""
        selectedLevel = Int(team.level)
        errorMessage = nil
        isLoading = false
        showingEditTeam = true
    }
    
    func updateTeam() {
        guard let team = editingTeam else {
            errorMessage = "No team selected for editing"
            return
        }

        let name = trimmedTeamName

        guard !name.isEmpty else {
            errorMessage = "Team name cannot be empty"
            return
        }

        guard availableLevels.contains(selectedLevel) else {
            errorMessage = "Team level must be between 1 and 7"
            return
        }

        isLoading = true
        errorMessage = nil

        context.perform { [weak self] in
            guard let self = self else { return }

            let teamInContext = self.context.object(with: team.objectID) as! Team
            teamInContext.name = name
            teamInContext.level = Int16(self.selectedLevel)

            do {
                try self.context.save()
                DispatchQueue.main.async {
                    self.isLoading = false
                    self.resetForm()
                }
            } catch {
                DispatchQueue.main.async {
                    self.errorMessage = "Failed to update team: \(error.localizedDescription)"
                    self.isLoading = false
                }
            }
        }
    }
    
    func resetForm() {
        newTeamName = ""
        selectedLevel = availableLevels.first ?? 1
        editingTeam = nil
        showingAddTeam = false
        showingEditTeam = false
        errorMessage = nil
        isLoading = false
    }

    // MARK: - Error Handling

    func clearError() {
        errorMessage = nil
    }
}
