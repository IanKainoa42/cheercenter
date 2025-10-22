import CoreData
import SwiftUI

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
    /// - Returns: A boolean indicating if the save was successful, to be used by the view for dismissal.
    func createStuntGroup() async -> Bool {
        guard isFormValid else {
            viewState = .validationError(stuntGroupState.validationErrorMessage)
            return false
        }
        
        viewState = .saving        
        do {
            try await stuntGroupViewModel.addStuntGroup(
                flyer: athlete(for: stuntGroupState.selectedFlyerId),
                spotter: athlete(for: stuntGroupState.selectedSpotterId),
                mainBase: athlete(for: stuntGroupState.selectedMainBaseId),
                sideBase: athlete(for: stuntGroupState.selectedSideBaseId),
                frontSpot: athlete(for: stuntGroupState.selectedFrontSpotId),
                groupName: stuntGroupState.groupName.isEmpty ? nil : stuntGroupState.groupName
            )
            
            viewState = .idle
            return true
        } catch {
            // Use the localizedDescription from the error, which is customized in StuntGroupError.
            viewState = .saveError(error.localizedDescription)
            return false
        }
    }
}
