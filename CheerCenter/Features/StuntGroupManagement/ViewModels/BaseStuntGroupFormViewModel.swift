import CoreData
import SwiftUI
import Foundation
import Combine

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
    @Published var alertMessage: String?
    @Published var isShowingAlert = false
    @Published var shouldDismiss = false

    // MARK: - Properties
    let availableAthletes: [Athlete]
    let stuntGroupViewModel: StuntGroupViewModel
    private let athleteLookup: [NSManagedObjectID: Athlete]
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Initializer
    init(stuntGroupViewModel: StuntGroupViewModel, stuntGroupState: StuntGroupState) {
        self.stuntGroupViewModel = stuntGroupViewModel
        self.stuntGroupState = stuntGroupState

        // Use the cached athletes from the shared ViewModel
        self.availableAthletes = stuntGroupViewModel.athletes.sorted {
            ($0.name ?? "") < ($1.name ?? "")
        }
        
        // Create a lookup dictionary for efficient O(1) athlete retrieval.
        self.athleteLookup = Dictionary(uniqueKeysWithValues: self.availableAthletes.map { ($0.objectID, $0) })

        
        // Observe viewState to automatically manage alerts.
        $viewState
            .receive(on: RunLoop.main)
            .sink { [weak self] newState in
                self?.handleViewStateChange(newState)
            }
            .store(in: &cancellables)
    }
    
    private func handleViewStateChange(_ newState: StuntGroupFormViewState) {
        switch newState {
        case .validationError(let message), .saveError(let message), .dataIntegrityError(let message):
            self.alertMessage = message
            self.isShowingAlert = true
        case .idle, .saving:
            break // Don't automatically hide the alert, let the user dismiss it.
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
        guard let id = id else { return nil }
        return athleteLookup[id]
    }
}