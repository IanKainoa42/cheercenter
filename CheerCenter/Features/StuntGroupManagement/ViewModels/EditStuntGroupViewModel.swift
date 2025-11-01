import CoreData
import SwiftUI
import Foundation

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
    func saveChanges() async {
        guard isFormValid else {
            viewState.setError(stuntGroupState.validationErrorMessage)
            return
        }
        
        viewState.setLoading(true)
        
        let groupNameToSave = stuntGroupState.groupName.trimmingCharacters(in: .whitespacesAndNewlines)
        
        do {
            try await stuntGroupViewModel.updateStuntGroup(
                stuntGroup,
                name: groupNameToSave,
                flyer: athlete(for: stuntGroupState.selectedFlyerId),
                spotter: athlete(for: stuntGroupState.selectedSpotterId),
                mainBase: athlete(for: stuntGroupState.selectedMainBaseId),
                sideBase: athlete(for: stuntGroupState.selectedSideBaseId),
                frontSpot: athlete(for: stuntGroupState.selectedFrontSpotId)
            )
            viewState.setLoading(false)
            shouldDismiss = true
        } catch {
            viewState.setError(error.localizedDescription)
        }
    }
}