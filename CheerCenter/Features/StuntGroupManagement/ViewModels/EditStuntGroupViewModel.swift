import CoreData
import Foundation
import SwiftUI

@MainActor
final class EditStuntGroupViewModel: BaseStuntGroupFormViewModel {
    // MARK: - Properties
    private let stuntGroup: StuntGroup

    init(stuntGroup: StuntGroup, stuntGroupViewModel: StuntGroupViewModel) {
        self.stuntGroup = stuntGroup
        super.init(
            stuntGroupViewModel: stuntGroupViewModel,
            stuntGroupState: StuntGroupState(from: stuntGroup))
    }

    // MARK: - Methods

    /// Validates the form and saves the changes to the stunt group.
    /// - Returns: A boolean indicating if the save was successful.
    func saveChanges() async {
        guard isFormValid else {
            viewState.setError(
                StuntGroupError.validationFailed(
                    stuntGroupState.validationErrorMessage ?? "An unknown validation error occurred"
                )
            )
            return
        }

        viewState.setLoading(true)

        let groupNameToSave = stuntGroupState.groupName.trimmingCharacters(
            in: .whitespacesAndNewlines)

        do {
            try await stuntGroupViewModel.updateStuntGroup(
                stuntGroup,
                name: groupNameToSave,
                flyer: stuntGroupState.selectedFlyer,
                spotter: stuntGroupState.selectedSpotter,
                mainBase: stuntGroupState.selectedMainBase,
                sideBase: stuntGroupState.selectedSideBase,
                frontSpot: stuntGroupState.selectedFrontSpot
            )
            viewState.setLoading(false)
            shouldDismiss = true
        } catch {
            viewState.setError(StuntGroupError.updateFailed(error))
        }
    }
}
