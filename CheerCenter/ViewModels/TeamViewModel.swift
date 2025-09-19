import CoreData
import SwiftUI
import Foundation

@MainActor
class TeamViewModel: BaseViewModelImpl {
    @Published var showingAddTeam = false
    @Published var showingEditTeam = false
    @Published var newTeamName = ""
    @Published var selectedLevel = 1
    @Published var editingTeam: Team?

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
        resetForm()
    }

    func addTeam() async {
        let name = trimmedTeamName

        if let validationError = validateNotEmpty(name, fieldName: "Team name") {
            setError(validationError)
            return
        }

        guard availableLevels.contains(selectedLevel) else {
            setError("Team level must be between 1 and 7")
            return
        }

        await performCoreDataOperationAndSave(
            operation: { context in
                let team = Team(context: context)
                team.id = UUID()
                team.name = name
                team.level = Int16(self.selectedLevel)
                team.createdDate = Date()
                return team
            },
            onSuccess: { _ in
                self.resetForm()
            }
        )
    }
    
    func deleteTeam(_ team: Team) async {
        await performCoreDataOperationAndSave(
            operation: { context in
                let teamInContext = context.object(with: team.objectID)
                context.delete(teamInContext)
                return ()
            }
        )
    }
    
    func editTeam(_ team: Team) {
        editingTeam = team
        newTeamName = team.name ?? ""
        selectedLevel = Int(team.level)
        clearError()
        showingEditTeam = true
    }

    func updateTeam() async {
        guard let team = editingTeam else {
            setError("No team selected for editing")
            return
        }

        let name = trimmedTeamName

        if let validationError = validateNotEmpty(name, fieldName: "Team name") {
            setError(validationError)
            return
        }

        guard availableLevels.contains(selectedLevel) else {
            setError("Team level must be between 1 and 7")
            return
        }

        await performCoreDataOperationAndSave(
            operation: { context in
                let teamInContext = context.object(with: team.objectID) as! Team
                teamInContext.name = name
                teamInContext.level = Int16(self.selectedLevel)
                return teamInContext
            },
            onSuccess: { _ in
                self.resetForm()
            }
        )
    }
    
    override func resetForm() {
        super.resetForm()
        newTeamName = ""
        selectedLevel = availableLevels.first ?? 1
        editingTeam = nil
        showingAddTeam = false
        showingEditTeam = false
    }
}
