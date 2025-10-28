import CoreData
import Foundation
import SwiftUI

/// Lightweight coordinator ViewModel that delegates to specialized services
@MainActor
final class AthleteViewModel: BaseViewModelImpl {
    // Service dependencies - injected via constructor
    private let crudService: AthleteCRUDService
    internal let skillAssignmentService: AthleteSkillAssignmentService
    internal let analyticsService: AthleteManagementAnalyticsService
    
    // MARK: - Initialization
    
    override init(coreDataService: BaseCoreDataService? = nil) {
        let service = coreDataService ?? BaseCoreDataService()
        
        // Initialize services with proper dependency injection
        self.crudService = AthleteCRUDService(context: service.context)
        self.skillAssignmentService = AthleteSkillAssignmentService(context: service.context)
        self.analyticsService = AthleteManagementAnalyticsService()
        
        super.init(coreDataService: service)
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
        crudService.canSubmitAthlete && !isLoading
    }
    
    // MARK: - Team Management
    
    func setTeam(_ team: Team) {
        crudService.setTeam(team)
        skillAssignmentService.setTeam(team)
    }
    
    // MARK: - Athlete CRUD Operations
    
    func prepareForAddAthlete() {
        crudService.prepareForAddAthlete()
        resetForm()
    }
    
    func addAthlete() async {
        do {
            _ = try await crudService.addAthlete()
            resetForm()
            notifyAthleteDataChanged()
        } catch {
            setError(error.localizedDescription)
        }
    }
    
    func deleteAthlete(_ athlete: Athlete) async {
        do {
            try await crudService.deleteAthlete(athlete)
            notifyAthleteDataChanged()
        } catch {
            setError(error.localizedDescription)
        }
    }
    
    // MARK: - Convenience Methods
    // Note: For direct service access, use viewModel.skillAssignmentService.method()
    // or viewModel.analyticsService.method()
    
    /// Convenience method that combines skill assignment data with analytics
    func getPrimaryRole(for athlete: Athlete) -> String {
        let assignments = skillAssignmentService.getSkillAssignments(for: athlete)
        return analyticsService.getPrimaryRole(for: athlete, skillAssignments: assignments)
    }
    
    // MARK: - Form Management
    
    override func resetForm() {
        crudService.resetForm()
    }
    
    // MARK: - Notifications
    
    /// Posts a notification when athlete data changes
    private func notifyAthleteDataChanged() {
        NotificationCenter.default.post(name: NSNotification.Name("AthleteDataChanged"), object: nil)
    }
}
