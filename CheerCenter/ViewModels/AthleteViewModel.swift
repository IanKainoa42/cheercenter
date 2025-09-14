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
    
    func setTeam(_ team: Team) {
        self.team = team
    }
    
    func addAthlete() {
        guard !newAthleteName.isEmpty, let team = team else {
            errorMessage = "Athlete name cannot be empty or no team selected"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        context.perform { [weak self] in
            guard let self = self else { return }
            
            let athlete = Athlete(context: self.context)
            athlete.id = UUID()
            athlete.name = self.newAthleteName
            athlete.team = team
            
            do {
                try self.context.save()
                DispatchQueue.main.async {
                    self.isLoading = false
                    self.newAthleteName = ""
                    self.showingAddAthlete = false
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
    
    // MARK: - Helper Methods
    
    func getAthleteName(_ athlete: Athlete) -> String {
        return athlete.name ?? "Unknown Athlete"
    }
    
    func getAthleteTeam(_ athlete: Athlete) -> Team? {
        return athlete.team
    }
    
    // MARK: - Error Handling
    
    func clearError() {
        errorMessage = nil
    }
}
