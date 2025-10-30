
import CoreData
import SwiftUI
import Foundation

@MainActor
final class AddStuntGroupViewModel: BaseStuntGroupFormViewModel {
    // MARK: - Properties
    let team: Team

    // MARK: - Initializer
    @MainActor
    init(team: Team, stuntGroupViewModel: StuntGroupViewModel, stuntGroupState: StuntGroupState? = nil) {
        self.team = team
        super.init(stuntGroupViewModel: stuntGroupViewModel, stuntGroupState: stuntGroupState ?? StuntGroupState())
    }
    
    /// Validates the form and initiates the save operation.
    func createStuntGroup() async {
        guard isFormValid else {
            viewState.setError(stuntGroupState.validationErrorMessage)
            return
        }
        
        await withLoading(operation: {
            // Names are always auto-generated - pass nil to trigger auto-generation
            try await self.stuntGroupViewModel.addStuntGroup(
                flyer: self.athlete(for: self.stuntGroupState.selectedFlyerId),
                spotter: self.athlete(for: self.stuntGroupState.selectedSpotterId),
                mainBase: self.athlete(for: self.stuntGroupState.selectedMainBaseId),
                sideBase: self.athlete(for: self.stuntGroupState.selectedSideBaseId),
                frontSpot: self.athlete(for: self.stuntGroupState.selectedFrontSpotId),
                groupName: nil  // Always auto-generate names
            )
        }, onSuccess: { _ in
            self.shouldDismiss = true
        })
    }
}

