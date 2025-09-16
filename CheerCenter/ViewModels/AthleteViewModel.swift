import CoreData
import Foundation
import SwiftUI

@MainActor
class AthleteViewModel: ObservableObject {
    @Published var showingAddAthlete = false
    @Published var newAthleteName = ""
    @Published var errorMessage: String?
    @Published var isLoading = false

    private let context = PersistenceController.shared.container.viewContext
    private var team: Team?

    private var trimmedAthleteName: String {
        newAthleteName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var canSubmitAthlete: Bool {
        !trimmedAthleteName.isEmpty && team != nil && !isLoading
    }

    func setTeam(_ team: Team) {
        self.team = team
    }

    func prepareForAddAthlete() {
        newAthleteName = ""
        errorMessage = nil
        isLoading = false
    }

    func addAthlete() {
        guard let team = team else {
            errorMessage = "No team selected"
            return
        }

        let name = trimmedAthleteName

        guard !name.isEmpty else {
            errorMessage = "Athlete name cannot be empty"
            return
        }

        isLoading = true
        errorMessage = nil

        defer { isLoading = false }

        do {
            let athlete = Athlete(context: context)
            athlete.id = UUID()
            athlete.name = name
            athlete.team = team

            try context.save()
            resetForm()
        } catch {
            errorMessage = "Failed to save athlete: \(error.localizedDescription)"
        }
    }
    
    func deleteAthlete(_ athlete: Athlete) {
        isLoading = true
        errorMessage = nil

        defer { isLoading = false }

        do {
            context.delete(athlete)
            try context.save()
        } catch {
            errorMessage = "Failed to delete athlete: \(error.localizedDescription)"
        }
    }

    // MARK: - Error Handling

    func clearError() {
        errorMessage = nil
    }

    func resetForm() {
        newAthleteName = ""
        errorMessage = nil
        showingAddAthlete = false
        isLoading = false
    }
}
