import CoreData
import SwiftUI
import Foundation

/// Represents the possible states of the AddStuntGroupView.
enum AddStuntGroupViewState: Equatable {
    case idle
    case saving
    case validationError(String)
    case saveError(String)
}

@MainActor
final class AddStuntGroupViewModel: ObservableObject {
    // MARK: - Published Properties
    @Published var assignmentState = StuntGroupState()
    @Published var viewState: AddStuntGroupViewState = .idle
    
    // MARK: - Properties
    let team: Team
    let availableAthletes: [Athlete]
    private let stuntGroupViewModel: StuntGroupViewModel
    
    // MARK: - Initializer
    init(team: Team, stuntGroupViewModel: StuntGroupViewModel) {
        self.team = team
        self.stuntGroupViewModel = stuntGroupViewModel
        
        // Use the cached athletes from the shared ViewModel
        self.availableAthletes = stuntGroupViewModel.athletes.sorted {
            ($0.name ?? "") < ($1.name ?? "")
        }
    }
    
    // MARK: - Computed Properties
    var hasAnyAssignments: Bool {
        assignmentState.flyerId != nil ||
        assignmentState.spotterId != nil ||
        assignmentState.mainBaseId != nil ||
        assignmentState.sideBaseId != nil ||
        assignmentState.frontSpotId != nil
    }
    
    var isFormValid: Bool {
        assignmentState.isFormValid
    }
    
    // MARK: - Methods
    
    func athlete(for id: NSManagedObjectID?) -> Athlete? {
        guard let id = id else { return nil }
        return availableAthletes.first { $0.objectID == id }
    }
    
    func clearAllSelections() {
        assignmentState.clearAllSelections()
    }
    
    /// Validates the form and initiates the save operation.
    /// - Returns: A boolean indicating if the save was successful, to be used by the view for dismissal.
    func createStuntGroup() async -> Bool {
        guard isFormValid else {
            if assignmentState.hasDuplicateAssignments {
                viewState = .validationError("Each athlete can only be assigned to one position.")
            } else {
                viewState = .validationError("A stunt group requires at least a flyer, a spotter, and one base.")
            }
            return false
        }
        
        viewState = .saving
        return await saveStuntGroup()
    }
    
    /// Performs the asynchronous save operation for the stunt group.
    /// - Returns: A boolean indicating whether the save operation succeeded.
    private func saveStuntGroup() async -> Bool {
        stuntGroupViewModel.setTeam(team)
        
        do {
            try await stuntGroupViewModel.addStuntGroup(
                flyer: athlete(for: assignmentState.flyerId), 
                spotter: athlete(for: assignmentState.spotterId), 
                mainBase: athlete(for: assignmentState.mainBaseId), 
                sideBase: athlete(for: assignmentState.sideBaseId), 
                frontSpot: athlete(for: assignmentState.frontSpotId), 
                groupName: assignmentState.groupName.isEmpty ? nil : assignmentState.groupName
            )
            
            viewState = .idle
            return true // Signal success
        } catch {
            let errorMessage: String
            if let stuntError = error as? StuntGroupError {
                errorMessage = stuntError.localizedDescription
            } else {
                errorMessage = "An unexpected error occurred while saving the stunt group. Please try again."
            }
            viewState = .saveError(errorMessage)
            return false // Signal failure
        }
    }
}
