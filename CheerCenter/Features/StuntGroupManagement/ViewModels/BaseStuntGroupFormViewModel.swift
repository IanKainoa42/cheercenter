import CoreData
import SwiftUI

/// A unified state representation for stunt group forms.
enum StuntGroupFormViewState: Equatable {
    case idle
    case saving
    case validationError(String)
    case saveError(String)
    case dataIntegrityError(String)
}

/// A base ViewModel containing shared logic for `Add` and `Edit` stunt group forms.
@MainActor
class BaseStuntGroupFormViewModel: ObservableObject {
    // MARK: - Published Properties
    @Published var stuntGroupState: StuntGroupState
    @Published var viewState: StuntGroupFormViewState = .idle

    // MARK: - Properties
    let availableAthletes: [Athlete]
    let stuntGroupViewModel: StuntGroupViewModel

    // MARK: - Initializer
    init(stuntGroupViewModel: StuntGroupViewModel, stuntGroupState: StuntGroupState) {
        self.stuntGroupViewModel = stuntGroupViewModel
        self.stuntGroupState = stuntGroupState

        // Use the cached athletes from the shared ViewModel
        self.availableAthletes = stuntGroupViewModel.athletes.sorted {
            ($0.name ?? "") < ($1.name ?? "")
        }
    }

    // MARK: - Computed Properties
    var hasAnyAssignments: Bool {
        stuntGroupState.hasAnyAssignments
    }

    var isFormValid: Bool {
        stuntGroupState.isFormValid
    }

    // MARK: - Methods
    func clearAllSelections() {
        stuntGroupState.clearAllSelections()
    }

    func athlete(for id: NSManagedObjectID?) -> Athlete? {
        stuntGroupState.athlete(for: id, from: availableAthletes)
    }
}