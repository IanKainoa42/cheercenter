import Combine
import CoreData
import Foundation
import SwiftUI

/// A base ViewModel containing shared logic for `Add` and `Edit` stunt group forms.
@MainActor
class BaseStuntGroupFormViewModel: ObservableObject, BaseViewModel {
    // MARK: - Published Properties
    @Published var stuntGroupState: StuntGroupState
    @Published var viewState = ViewState()
    @Published var alertMessage: String?
    @Published var isShowingAlert = false
    @Published var shouldDismiss = false

    // MARK: - Properties
    let availableAthletes: [Athlete]
    let stuntGroupViewModel: StuntGroupViewModel
    // swiftlint:disable:next nsmanagedobjectid
    private let athleteLookup: [NSManagedObjectID: Athlete]
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Initializer
    init(stuntGroupViewModel: StuntGroupViewModel, stuntGroupState: StuntGroupState) {
        self.stuntGroupViewModel = stuntGroupViewModel
        self.stuntGroupState = stuntGroupState

        // Use the cached athletes from the shared ViewModel
        self.availableAthletes = stuntGroupViewModel.athletes.sorted {
            (athlete1: Athlete, athlete2: Athlete) in
            AthleteNameFormatter.fullName(for: athlete1) < AthleteNameFormatter.fullName(for: athlete2)
        }

        // Create a lookup dictionary for efficient O(1) athlete retrieval.
        self.athleteLookup = Dictionary(
            uniqueKeysWithValues: self.availableAthletes.map { ($0.objectID, $0) })

        // Forward nested ObservableObject changes so parent views
        // re-evaluate computed properties like isFormValid.
        stuntGroupState.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)

        // Observe viewState to automatically manage alerts.
        viewState.$showingError
            .receive(on: RunLoop.main)
            .sink { [weak self] isShowing in
                if isShowing {
                    self?.alertMessage = self?.viewState.error?.localizedDescription
                    self?.isShowingAlert = true
                }
            }
            .store(in: &cancellables)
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

    // swiftlint:disable:next nsmanagedobjectid
    func athlete(for id: NSManagedObjectID?) -> Athlete? {
        guard let id = id else { return nil }
        return athleteLookup[id]
    }
}
