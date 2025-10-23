//
//  PracticeTrackerViewModel.swift
//  CheerCenter - Unified ViewModel for Practice Tracking and Analytics
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation

/// Data model for the practice tracker overview section
struct PracticeTrackerOverviewData {
    let isCalculating: Bool
    let totals: PracticeAnalytics.Totals
    let sessionCount: Int
    let topSkillIssues: [PracticeAnalytics.SkillSummary]
    let athleteLoads: [PracticeAnalytics.AthleteSummary]
}

@MainActor
final class PracticeTrackerViewModel: BaseViewModelImpl {
    // MARK: - Published Properties (from PracticeSessionViewModel)
    @Published var showingAddSession = false
    @Published var sessionDate = Date()
    @Published var focus = ""
    @Published var notes = ""
    @Published var lastCreatedSessionID: NSManagedObjectID?

    // MARK: - Presentation State
    @Published var selectedSession: PracticeSession?
    @Published var showingSessionDetail = false
    @Published var sessionPendingDeletion: PracticeSession?
    @Published var showingDeleteAlert = false

    // MARK: - Published Properties (for Analytics from PracticeTrackerView)
    @Published var isCalculating = false
    @Published var totals: PracticeAnalytics.Totals?
    @Published var cachedTopSkillIssues: [PracticeAnalytics.SkillSummary] = []
    @Published var cachedAthleteLoads: [PracticeAnalytics.AthleteSummary] = []
    
    // MARK: - Private State
    private var analyticsTask: Task<Void, Never>?
    private var team: Team?
    
    // MARK: - Computed Properties
    
    var context: NSManagedObjectContext {
        coreDataService.context
    }
    
    // MARK: - Constants
    
    private static let maxFocusLength = 100
    private static let maxNotesLength = 500

    func setTeam(_ team: Team) {
        self.team = team
    }
    
    func prepareForNewSession(defaultFocus: String? = nil) {
        sessionDate = Date()
        focus = defaultFocus ?? ""
        notes = ""
        clearError()
        showingAddSession = true
    }
    
    // MARK: - Form Validation
    
    /// Validates the current form data
    /// - Returns: Array of validation error messages, empty if valid
    func validateForm() -> [String] {
        var errors: [String] = []
        
        if focus.count > Self.maxFocusLength {
            errors.append("Focus cannot exceed \(Self.maxFocusLength) characters")
        }
        
        if notes.count > Self.maxNotesLength {
            errors.append("Notes cannot exceed \(Self.maxNotesLength) characters")
        }
        
        return errors
    }
    
    /// Checks if the form is valid
    var isFormValid: Bool {
        validateForm().isEmpty
    }
    
    func createSession(
        for team: Team,
        context: NSManagedObjectContext,
        sessionDate: Date,
        runThruType: RunThruType,
        selectedSections: Set<String>,
        attendance: [NSManagedObjectID: AttendanceStatus],
        mistakes: [MistakeReport],
        allRoutineSkills: [NSManagedObject],
        focus: String = "",
        notes: String = ""
    ) async {
        await performCoreDataOperationAndSave(
            operation: { [weak self] backgroundContext in
                guard let self = self else { throw PracticeSessionError.sessionContextResolutionFailed }
                
                let allAttempted = PerformanceBuilderService.buildAttemptedPerformances(
                    allRoutineSkills: allRoutineSkills,
                    runThruType: runThruType,
                    selectedSections: selectedSections,
                    attendance: attendance
                )
                
                let mergedPerformances = PerformanceBuilderService.applyMistakes(allAttempted: allAttempted, mistakes: mistakes)

                guard let teamInContext = backgroundContext.object(with: team.objectID) as? Team else {
                    throw PracticeSessionError.teamContextResolutionFailed
                }

                let session = PracticeSession(context: backgroundContext)
                session.id = UUID()
                session.date = sessionDate
                session.focus = focus.isEmpty ? nil : focus
                session.notes = notes.isEmpty ? nil : notes

                session.team = teamInContext
                session.routine = teamInContext.routine

                // Create skill performance records for every attempted skill
                try self.createSkillPerformances(from: mergedPerformances, for: session, in: backgroundContext)

                return session
            },
            onSuccess: { (session: PracticeSession) in
                self.lastCreatedSessionID = session.objectID
                self.resetForm()
            }
        )
    }
    
    // MARK: - Session Creation Helpers
    
    /// Creates skill performance records from performance data
    /// - Parameters:
    ///   - skillPerformances: Array of performance data to create records from
    ///   - session: The practice session to associate performances with
    ///   - context: The Core Data context to create records in
    /// - Throws: PracticeSessionError for validation failures
    private func createSkillPerformances(from skillPerformances: [SkillPerformanceData], for session: PracticeSession, in context: NSManagedObjectContext) throws {
        for performanceData in skillPerformances {
            // Validate performance data before processing
            guard performanceData.deduction >= 0 else {
                throw PracticeSessionError.invalidDeduction(performanceData.deduction)
            }
            
            // Validate required fields
            guard performanceData.skill.objectID.persistentStore != nil else {
                throw PracticeSessionError.sessionContextResolutionFailed
            }
            
            // Validate skill exists in context
            guard let skill = context.object(with: performanceData.skill.objectID) as? Skill else {
                throw PracticeSessionError.sessionContextResolutionFailed
            }
            
            let skillPerformance = SkillPerformance(context: context)
            skillPerformance.id = UUID()
            skillPerformance.status = performanceData.status.rawValue
            skillPerformance.deductionValue = performanceData.deduction
            skillPerformance.notes = performanceData.notes
            skillPerformance.skill = skill
            
            if let athlete = performanceData.athlete {
                skillPerformance.athlete = context.object(with: athlete.objectID) as? Athlete
            } else {
                skillPerformance.athlete = nil
            }
            
            if let stuntGroup = performanceData.stuntGroup {
                skillPerformance.stuntGroup = context.object(with: stuntGroup.objectID) as? StuntGroup
            } else {
                skillPerformance.stuntGroup = nil
            }
            
            skillPerformance.skillNameSnapshot = performanceData.skill.value(forKey: "name") as? String
            skillPerformance.athleteNameSnapshot = performanceData.athlete?.value(forKey: "name") as? String
            skillPerformance.session = session
        }
    }

    func deleteSession(_ session: PracticeSession) async {
        await performCoreDataOperationAndSave(
            operation: { backgroundContext in
                let sessionInContext = backgroundContext.object(with: session.objectID)
                backgroundContext.delete(sessionInContext)
                return ()
            }
        )
    }

    // MARK: - Category Management
    
    /// Get performance data by category for a session
    func getPerformanceDataByCategory(for session: PracticeSession) -> [String: [SkillPerformance]] {
        guard let performances = session.performances?.allObjects as? [SkillPerformance] else { return [:] }
        
        return Dictionary(grouping: performances) { performance in
            performance.skill?.category?.value(forKey: "name") as? String ?? "Unknown"
        }
    }
    
    /// Get hit rate by category for a session
    func getHitRateByCategory(for session: PracticeSession) -> [String: Double] {
        let categoryPerformances = getPerformanceDataByCategory(for: session)
        
        var hitRates: [String: Double] = [:]
        for (categoryName, performances) in categoryPerformances {
            let hits = performances.filter { $0.statusValue.isHit }.count
            let hitRate = !performances.isEmpty ? Double(hits) / Double(performances.count) : 0.0
            hitRates[categoryName] = hitRate
        }
        return hitRates
    }
    
    /// Get all available categories
    /// - Returns: Array of category objects, empty array if service fails
    func getAllCategories() -> [NSManagedObject] {
        CategoryService.shared.getAllCategories()
    }
    
    /// Seeds performance records for all skills in a session's routine
    /// Creates hit performances for each skill based on athlete assignments and stunt group configurations
    /// - Parameters:
    ///   - session: The practice session to seed performances for
    ///   - context: The Core Data context to perform operations in
    func seedPerformances(for session: PracticeSession, context: NSManagedObjectContext) async {
        await performCoreDataOperationAndSave { backgroundContext in
                guard let sessionInContext = backgroundContext.object(with: session.objectID) as? PracticeSession else {
                    throw PracticeSessionError.sessionContextResolutionFailed
                }
                PerformanceSeedingService.seedPerformances(for: sessionInContext, in: backgroundContext)
            }
    }
    
    override func resetForm() {
        sessionDate = Date()
        focus = ""
        notes = ""
        showingAddSession = false
        clearError()
    }
    
    // MARK: - Analytics Logic (from original PracticeTrackerViewModel)
    
    /// Updates analytics if the session data has changed.
    func updateAnalyticsIfNeeded() async {
        guard let team = self.team else { return }
        let request = CoreDataRequestBuilder.createPracticeSessionFetchRequest(for: team)
        do {
            let sessions = try context.fetch(request)
            await loadAnalyticsAsync(for: sessions)
        } catch {
            setError("Failed to fetch sessions for analytics: \(error.localizedDescription)")
        }
    }
    
    /// Cancels any ongoing analytics calculations.
    func cancelAnalytics() {
        analyticsTask?.cancel()
    }
    
    /// Asynchronously loads and calculates practice analytics.
    private func loadAnalyticsAsync(for sessions: [PracticeSession]) async {
        analyticsTask?.cancel() // Cancel any existing task
        
        analyticsTask = Task { [weak self] in
            guard let self = self else { return }
            
            guard !Task.isCancelled else { return }
            
            self.setIsCalculating(true)

            if let analytics = await PracticeAnalyticsService.calculateAnalytics(for: sessions) {
                await MainActor.run {
                    self.totals = analytics.totals
                    self.cachedTopSkillIssues = analytics.topSkillIssues
                    self.cachedAthleteLoads = analytics.athleteLoads
                }
            }

            self.setIsCalculating(false)
        }
    }
    
    private func setIsCalculating(_ value: Bool) {
        isCalculating = value
    }
    
    /// Creates a data object for the overview section by combining ViewModel state with session data from the view.
    /// - Parameter sessionCount: The number of sessions from the view's FetchRequest.
    /// - Returns: A `PracticeTrackerOverviewData` instance.
    func overviewData(sessionCount: Int) -> PracticeTrackerOverviewData {
        return PracticeTrackerOverviewData(
            isCalculating: self.isCalculating,
            totals: self.totals ?? PracticeAnalytics.Totals(
                attempts: 0,
                totalDeduction: 0,
                majorFaults: 0,
                hitRate: 0,
                averageDeduction: 0,
                notAttempted: 0
            ),
            sessionCount: sessionCount,
            topSkillIssues: self.cachedTopSkillIssues,
            athleteLoads: self.cachedAthleteLoads
        )
    }
}
