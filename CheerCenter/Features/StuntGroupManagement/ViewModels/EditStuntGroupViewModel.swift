import CoreData
import SwiftUI

/// Represents the possible states of the EditStuntGroupView.
enum EditStuntGroupViewState: Equatable {
    case idle
    case saving
    case validationError(String)
    case saveError(String)
}

@MainActor
final class EditStuntGroupViewModel: ObservableObject {
    // MARK: - Published Properties
    @Published var stuntGroupState: StuntGroupState
    @Published var viewState: EditStuntGroupViewState = .idle
    
    // MARK: - Properties
    private let stuntGroup: StuntGroup
    private let stuntGroupViewModel: StuntGroupViewModel
    let availableAthletes: [Athlete]

    init(stuntGroup: StuntGroup, stuntGroupViewModel: StuntGroupViewModel) {
        self.stuntGroup = stuntGroup
        self.stuntGroupViewModel = stuntGroupViewModel
        
        // Initialize the form state from the existing stunt group
        self._stuntGroupState = Published(initialValue: StuntGroupState(from: stuntGroup))
        
        // Use the cached athletes from the shared ViewModel for the pickers
        self.availableAthletes = stuntGroupViewModel.athletes.sorted {
            ($0.name ?? "") < ($1.name ?? "")
        }
    }
    
    // MARK: - Validation
    
    /// Checks if the form is valid for saving.
    var isFormValid: Bool {
        stuntGroupState.isFormValid
    }

    // MARK: - Methods
    
    /// Safely retrieves an athlete instance from the available list by its ID.
    func athlete(for id: NSManagedObjectID?) -> Athlete? {
        guard let id = id else { return nil }
        return availableAthletes.first { $0.objectID == id }
    }
    
    /// Validates the form and saves the changes to the stunt group.
    /// - Returns: A boolean indicating if the save was successful.
    func saveChanges() async -> Bool {
        guard isFormValid else {
            if stuntGroupState.hasDuplicateAssignments {
                viewState = .validationError("Each athlete can only be assigned to one position.")
            } else {
                viewState = .validationError("A stunt group requires at least a flyer, a spotter, and one base.")
            }
            return false
        }
        
        viewState = .saving
        
        do {
            try await stuntGroupViewModel.updateStuntGroup(
                stuntGroup,
                name: stuntGroupState.groupName,
                flyer: athlete(for: stuntGroupState.selectedFlyerId),
                spotter: athlete(for: stuntGroupState.selectedSpotterId),
                mainBase: athlete(for: stuntGroupState.selectedMainBaseId),
                sideBase: athlete(for: stuntGroupState.selectedSideBaseId),
                frontSpot: athlete(for: stuntGroupState.selectedFrontSpotId)
            )
            viewState = .idle
            return true
        } catch {
            viewState = .saveError(error.localizedDescription)
            return false
        }
    }
}