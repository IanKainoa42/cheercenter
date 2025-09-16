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
        
        context.perform { [weak self] in
            guard let self = self else { return }

            let athlete = Athlete(context: self.context)
            athlete.id = UUID()
            athlete.name = name
            athlete.team = team

            do {
                try self.context.save()
                DispatchQueue.main.async {
                    self.isLoading = false
                    self.resetForm()
                }
            } catch {
                DispatchQueue.main.async {
                    self.errorMessage = "Failed to save athlete: \(error.localizedDescription)"
                    self.isLoading = false
                }
            }
        }
    }
    
    func deleteAthlete(_ athlete: Athlete) {
        isLoading = true
        errorMessage = nil
        
        context.perform { [weak self] in
            guard let self = self else { return }
            
            self.context.delete(athlete)
            
            do {
                try self.context.save()
                DispatchQueue.main.async {
                    self.isLoading = false
                }
            } catch {
                DispatchQueue.main.async {
                    self.errorMessage = "Failed to delete athlete: \(error.localizedDescription)"
                    self.isLoading = false
                }
            }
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
