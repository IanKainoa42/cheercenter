import Combine
import CoreData
import Foundation
import SwiftUI

/// Lightweight coordinator ViewModel that delegates to specialized services
@MainActor
public final class AthleteViewModel: ObservableObject, BaseViewModel {
    @Published public var viewState = ViewState()

    // Service dependencies - injected via constructor
    private let crudService: AthleteCRUDService
    internal let skillAssignmentService: AthleteSkillAssignmentService
    internal let analyticsService: AthleteManagementAnalyticsService

    // MARK: - Private Properties
    private var cancellables = Set<AnyCancellable>()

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
        crudService.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)

        skillAssignmentService.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)

        analyticsService.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
    }

    // MARK: - Published Properties (delegated to services)

    var showingAddAthlete: Bool {
        get { crudService.showingAddAthlete }
        set { crudService.showingAddAthlete = newValue }
    }

    var newAthleteName: String {
        get { crudService.newAthleteName }
        set { crudService.newAthleteName = newValue }
    }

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

    var canSubmitAthlete: Bool {
        crudService.canSubmitAthlete && !viewState.isLoading
    }

    // MARK: - Team Management

    func setTeam(_ team: Team) {
        crudService.setTeam(team)
        skillAssignmentService.setTeam(team)
    }

    // MARK: - Athlete CRUD Operations

    func prepareForAddAthlete() {
        crudService.prepareForAddAthlete()
        crudService.resetForm()
    }

    func addAthlete() async {
        await withLoading(operation: {
            let name = self.crudService.newAthleteName
            _ = try await self.crudService.addAthlete()
            AppLogger.info(
                "AthleteViewModel: Successfully added athlete \(name)", category: .business)
            self.crudService.resetForm()
            self.notifyAthleteDataChanged()
        })
    }

    func deleteAthlete(_ athlete: Athlete) async {
        await withLoading(operation: {
            AppLogger.info(
                "AthleteViewModel: Deleting athlete \(athlete.name ?? "Unknown")",
                category: .business)
            try await self.crudService.deleteAthlete(athlete)
            self.notifyAthleteDataChanged()
        })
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
