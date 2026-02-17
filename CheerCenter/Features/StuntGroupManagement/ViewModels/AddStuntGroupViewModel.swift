import CoreData
import Foundation
import SwiftUI

@MainActor
final class AddStuntGroupViewModel: BaseStuntGroupFormViewModel {
    // MARK: - Properties
    let team: Team

    // MARK: - Initializer
    @MainActor
    init(
        team: Team, stuntGroupViewModel: StuntGroupViewModel,
        stuntGroupState: StuntGroupState? = nil
    ) {
        self.team = team
        let state = stuntGroupState ?? StuntGroupState()
        // Configure state for smart naming
        state.team = team
        state.context = team.managedObjectContext
        state.updateOtherAssignments()

        super.init(
            stuntGroupViewModel: stuntGroupViewModel,
            stuntGroupState: state)
    }

    /// Validates the form and initiates the save operation.
    func createStuntGroup() async {
        guard isFormValid else {
            viewState.setError(
                StuntGroupError.validationFailed(
                    stuntGroupState.validationErrorMessage
                )
            )
            return
        }

        await withLoading(
            operation: {
                // Names are always auto-generated - pass nil to trigger auto-generation
                try await self.stuntGroupViewModel.addStuntGroup(
                    flyer: self.stuntGroupState.selectedFlyer,
                    spotter: self.stuntGroupState.selectedSpotter,
                    mainBase: self.stuntGroupState.selectedMainBase,
                    sideBase: self.stuntGroupState.selectedSideBase,
                    frontSpot: self.stuntGroupState.selectedFrontSpot,
                    groupName: nil  // Always auto-generate names
                )
            },
            onSuccess: { _ in
                self.shouldDismiss = true
            })
    }
}
