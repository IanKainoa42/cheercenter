import CoreData
import Foundation
import SwiftUI

/// Lightweight coordinator ViewModel that delegates to specialized services
@MainActor
class AthleteViewModel: BaseViewModelImpl {
    // Service dependencies
    private let crudService = AthleteCRUDService()
    private let skillAssignmentService = AthleteSkillAssignmentService()
    private let analyticsService = AthleteManagementAnalyticsService()
    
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
            let _ = try await crudService.addAthlete()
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
    
    // MARK: - Skill Assignment Management
    
    func loadAthleteSkillAssignments() {
        skillAssignmentService.loadAthleteSkillAssignments()
    }
    
    func getSkillAssignments(for athlete: Athlete) -> [SkillAssignment] {
        skillAssignmentService.getSkillAssignments(for: athlete)
    }
    
    func getSkillAssignmentStats(for athlete: Athlete) -> AthleteSkillStats {
        skillAssignmentService.getSkillAssignmentStats(for: athlete)
    }
    
    func getSkillsForCategory(_ category: NSManagedObject, for athlete: Athlete) -> [Skill] {
        skillAssignmentService.getSkillsForCategory(category, for: athlete)
    }
    
    func getCategoriesForAthlete(_ athlete: Athlete) -> [NSManagedObject] {
        skillAssignmentService.getCategoriesForAthlete(athlete)
    }
    
    func getSkillCountByCategory(for athlete: Athlete) -> [String: Int] {
        skillAssignmentService.getSkillCountByCategory(for: athlete)
    }
    
    func getAllCategories() -> [NSManagedObject] {
        skillAssignmentService.getAllCategories()
    }
    
    func getWorkloadIntensity(for athlete: Athlete) -> Double {
        skillAssignmentService.getWorkloadIntensity(for: athlete)
    }
    
    // MARK: - Analytics Methods
    
    func showAnalytics(for athlete: Athlete) {
        analyticsService.showAnalytics(for: athlete)
    }
    
    func getPerformanceSummary(for athlete: Athlete) -> AthleteQuickStats {
        analyticsService.getPerformanceSummary(for: athlete)
    }
    
    func getPrimaryRole(for athlete: Athlete) -> String {
        let assignments = getSkillAssignments(for: athlete)
        return analyticsService.getPrimaryRole(for: athlete, skillAssignments: assignments)
    }
    
    func getTopPerformingSkills(for athlete: Athlete, limit: Int = 3) -> [TopSkillPerformance] {
        return analyticsService.getTopPerformingSkills(for: athlete, limit: limit)
    }
    
    func getSkillsNeedingImprovement(for athlete: Athlete, limit: Int = 3) -> [TopSkillPerformance] {
        return analyticsService.getSkillsNeedingImprovement(for: athlete, limit: limit)
    }
    
    func clearAnalyticsSelection() {
        analyticsService.clearAnalyticsSelection()
    }
    
    // MARK: - Form Management
    
    override func resetForm() {
        super.resetForm()
        crudService.resetForm()
    }
    
    // MARK: - Notifications
    
    /// Posts a notification when athlete data changes
    private func notifyAthleteDataChanged() {
        NotificationCenter.default.post(name: .athleteDataChanged, object: nil)
    }
}
