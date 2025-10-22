import CoreData
import SwiftUI

@MainActor
final class EditStuntGroupViewModel: BaseStuntGroupFormViewModel {
    // MARK: - Properties
    private let stuntGroup: StuntGroup

    init(stuntGroup: StuntGroup, stuntGroupViewModel: StuntGroupViewModel) {
        self.stuntGroup = stuntGroup
        super.init(stuntGroupViewModel: stuntGroupViewModel, stuntGroupState: StuntGroupState(from: stuntGroup))
    }

    // MARK: - Methods

    /// Validates the form and saves the changes to the stunt group.
    /// - Returns: A boolean indicating if the save was successful.
    func saveChanges() async -> Bool {
        guard isFormValid else {
            viewState = .validationError(stuntGroupState.validationErrorMessage)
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