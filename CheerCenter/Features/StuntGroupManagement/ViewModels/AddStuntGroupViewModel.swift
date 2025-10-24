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
    /// - Returns: A boolean indicating if the save was successful, to be used by the view for dismissal.
    func createStuntGroup() async {
        guard isFormValid else {
            viewState = .validationError(stuntGroupState.validationErrorMessage)
            return
        }
        
        viewState = .saving        
        let groupNameToSave = stuntGroupState.groupName.trimmingCharacters(in: .whitespacesAndNewlines)

        do {
            try await stuntGroupViewModel.addStuntGroup(
                flyer: athlete(for: stuntGroupState.selectedFlyerId),
                spotter: athlete(for: stuntGroupState.selectedSpotterId),
                mainBase: athlete(for: stuntGroupState.selectedMainBaseId),
                sideBase: athlete(for: stuntGroupState.selectedSideBaseId),
                frontSpot: athlete(for: stuntGroupState.selectedFrontSpotId),
                groupName: groupNameToSave.isEmpty ? nil : groupNameToSave
            )
            
            viewState = .idle
            shouldDismiss = true
        } catch let stuntError as StuntGroupError {
            // Provide more specific error messages based on the error type.
            switch stuntError {
            case .validationFailed(let message):
                viewState = .validationError(message)
            default:
                viewState = .saveError(stuntError.localizedDescription)
            }
        } catch {
            // Fallback for any other unexpected errors.
            viewState = .saveError(error.localizedDescription)
        }
    }
}
