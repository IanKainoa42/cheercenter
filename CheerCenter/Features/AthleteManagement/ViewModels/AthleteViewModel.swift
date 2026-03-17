import Combine
import CoreData
import Foundation
import SwiftUI

/// Lightweight coordinator ViewModel that delegates to specialized services
@MainActor
public final class AthleteViewModel: ObservableObject, BaseViewModel {
    @Published public var viewState = ViewState()

    // MARK: - Form State Properties
    @Published var showingAddAthlete = false
    @Published var newAthleteName = ""

    // Service dependencies - injected via constructor
    private let crudService: AthleteCRUDService
    internal let skillAssignmentService: AthleteSkillAssignmentService
    internal let analyticsService: AthleteManagementAnalyticsService

    // MARK: - Private Properties
    private var cancellables = Set<AnyCancellable>()
    private var currentTeam: Team?

    // MARK: - Initialization

    init(coreDataService: BaseCoreDataService? = nil) {
        let service = coreDataService ?? BaseCoreDataService()

        // Initialize services with proper dependency injection
        self.crudService = AthleteCRUDService(context: service.context)
        self.skillAssignmentService = AthleteSkillAssignmentService(context: service.context)
        self.analyticsService = AthleteManagementAnalyticsService()

        // Propagate changes from child services to this ViewModel
        setupChangePropagation()
    }

    private func setupChangePropagation() {
        // Note: crudService no longer needs change propagation as it's now a pure service without @Published state

        skillAssignmentService.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)

        analyticsService.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
    }

    // MARK: - Computed Properties (delegated to services)

    var athleteSkillAssignments: [UUID: [SkillAssignment]] {
        get { skillAssignmentService.athleteSkillAssignments }
        set { skillAssignmentService.athleteSkillAssignments = newValue }
    }

    var showingAnalytics: Bool {
        get { analyticsService.showingAnalytics }
        set { analyticsService.showingAnalytics = newValue }
    }

    var selectedAthleteForAnalytics: Athlete? {
        get { analyticsService.selectedAthleteForAnalytics }
        set { analyticsService.selectedAthleteForAnalytics = newValue }
    }

    var selectedAthleteForAnalyticsPublisher: Published<Athlete?>.Publisher {
        analyticsService.$selectedAthleteForAnalytics
    }

    var canSubmitAthlete: Bool {
        let trimmedName = newAthleteName.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedName.isEmpty || currentTeam == nil || viewState.isLoading {
            return false
        }

        let forbidden = ["athlete", "new athlete"]
        return !forbidden.contains(trimmedName.lowercased())
    }

    // MARK: - Team Management

    func setTeam(_ team: Team) {
        currentTeam = team
        skillAssignmentService.setTeam(team)
    }

    // MARK: - Athlete CRUD Operations

    func prepareForAddAthlete() {
        newAthleteName = ""
        showingAddAthlete = false
    }

    func addAthlete() async {
        guard let team = currentTeam else {
            AppLogger.error(
                "AthleteViewModel: No team selected when adding athlete", category: .business)
            return
        }

        await withLoading {
            _ = try await self.crudService.addAthlete(name: self.newAthleteName, to: team)
            AppLogger.info(
                "AthleteViewModel: Successfully added athlete", category: .business)
            self.newAthleteName = ""
            self.showingAddAthlete = false
            self.notifyAthleteDataChanged()
        }
    }

    func deleteAthlete(_ athlete: Athlete) async {
        await withLoading {
            AppLogger.info(
                "AthleteViewModel: Deleting athlete",
                category: .business)
            try await self.crudService.deleteAthlete(athlete)
            self.notifyAthleteDataChanged()
        }
    }

    func createPlaceholderAthletes(count: Int, for team: Team) async throws -> [Athlete] {
        try await crudService.addPlaceholderAthletes(count: count, to: team)
    }

    // MARK: - Convenience Methods
    // Note: For direct service access, use viewModel.skillAssignmentService.method()
    // or viewModel.analyticsService.method()

    /// Convenience method that combines skill assignment data with analytics
    func getPrimaryRole(for athlete: Athlete) -> String {
        let assignments = skillAssignmentService.getSkillAssignments(for: athlete)
        return analyticsService.getPrimaryRole(for: athlete, skillAssignments: assignments)
    }

    // MARK: - Notifications

    /// Posts a notification when athlete data changes
    private func notifyAthleteDataChanged() {
        NotificationCenter.default.post(
            name: NSNotification.Name("AthleteDataChanged"), object: nil)
    }
}
