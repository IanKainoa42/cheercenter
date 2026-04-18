import CoreData
import Foundation
import SwiftUI

@MainActor
final class EditStuntGroupViewModel: BaseStuntGroupFormViewModel {
    // MARK: - Properties
    private let stuntGroup: StuntGroup

    var hasChanges: Bool {
        let currentName = stuntGroupState.groupName.trimmingCharacters(in: .whitespacesAndNewlines)
        let originalName = stuntGroup.name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        return currentName != originalName ||
               stuntGroupState.selectedFlyer != stuntGroup.flyer ||
               stuntGroupState.selectedSpotter != stuntGroup.spotter ||
               stuntGroupState.selectedMainBase != stuntGroup.mainBase ||
               stuntGroupState.selectedSideBase != stuntGroup.sideBase ||
               stuntGroupState.selectedFrontSpot != stuntGroup.frontSpot
    }

    init(stuntGroup: StuntGroup, stuntGroupViewModel: StuntGroupViewModel) {
        self.stuntGroup = stuntGroup
        let state = StuntGroupState(from: stuntGroup)
        // Configure state for smart naming
        state.team = stuntGroup.team
        state.context = stuntGroup.managedObjectContext
        // Prevent auto-updating name when editing an existing group
        state.shouldAutoUpdateName = false
        state.updateOtherAssignments()

        super.init(
            stuntGroupViewModel: stuntGroupViewModel,
            stuntGroupState: state)
    }

    // MARK: - Methods

    /// Validates the form and saves the changes to the stunt group.
    /// - Returns: A boolean indicating if the save was successful.
    func saveChanges() async {
        guard isFormValid else {
            viewState.setError(
                StuntGroupError.validationFailed(
                    stuntGroupState.validationErrorMessage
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

    /// Deletes the stunt group and dismisses the view.
    func deleteGroup() async {
        viewState.setLoading(true)
        do {
            try await stuntGroupViewModel.deleteStuntGroup(stuntGroup)
            viewState.setLoading(false)
            shouldDismiss = true
        } catch {
            viewState.setLoading(false)
            viewState.setError(StuntGroupError.updateFailed(error)) // Reusing updateFailed or generic error
        }
    }
}
