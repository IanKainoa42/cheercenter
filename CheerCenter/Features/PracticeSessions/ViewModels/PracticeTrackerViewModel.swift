//
//  PracticeTrackerViewModel.swift
//  CheerCenter - Unified ViewModel for Practice Tracking and Analytics
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation
import Combine

/// Data model for the practice tracker overview section
struct PracticeTrackerOverviewData {
    let isCalculating: Bool
    let totals: PracticeAnalytics.Totals
    let sessionCount: Int
    let topSkillIssues: [PracticeAnalytics.SkillSummary]
    let athleteLoads: [PracticeAnalytics.AthleteSummary]
}

/// Encapsulates all state related to analytics to simplify management.
struct AnalyticsCache {
    var records: [SkillPerformanceRecord] = []
    var totals: PracticeAnalytics.Totals?
    var skillSummaries: [PracticeAnalytics.SkillSummary] = []
    var isLoading = false
}

/// Data model for the grouped skills section in the detail view.
struct GroupedSkillsData {
    let name: String
    let skills: [Skill]
}
@MainActor
final class PracticeTrackerViewModel: BaseViewModelImpl {
    // MARK: - Published Properties (from PracticeSessionViewModel)
    @Published var showingAddSession = false
    @Published var sessionDate = Date()
    @Published var focus = ""
    @Published var notes = ""
    // State for the "Add Session" form
    @Published var runThruType: RunThruType = .fullOut
    @Published var selectedSections: Set<String> = []
    @Published var sessionsNeedRefresh = false
    @Published var attendanceStatuses: [NSManagedObjectID: AttendanceStatus] = [:]
    @Published var isSavingSession = false // New property for saving state
    @Published var shouldDismissAddSession = false // New property to signal dismissal
    @Published var reportedMistakes: [MistakeReport] = []
    @Published var lastCreatedSessionID: NSManagedObjectID?
    // MARK: - Presentation State
    @Published var selectedSession: PracticeSession?
    @Published var showingSessionDetail = false
    @Published var sessionPendingDeletion: PracticeSession?
    @Published var showingDeleteAlert = false

    // MARK: - Published Properties (for Analytics from PracticeTrackerView)
    @Published var isCalculating = false
    @Published var overviewData: PracticeTrackerOverviewData?
    @Published var detailAnalyticsCache = AnalyticsCache()
    @Published var detailGroupedSkills: [GroupedSkillsData] = []
    
    // MARK: - Scoring Properties
    @Published var calculatedScore: Double?
    @Published var scoringGuidance: String?
    @Published var isCalculatingScore = false

    
    // MARK: - Private State
    private var analyticsTask: Task<Void, Never>?
    var team: Team?
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Computed Properties
    
    var context: NSManagedObjectContext {
        coreDataService.context
    }
    
    var teamAthletes: [Athlete] {
        guard let team = self.team else { return [] }
        return (team.athletes as? Set<Athlete> ?? []).sorted {
            $0.name ?? "" < $1.name ?? ""
        }
    }

    var allRoutineSkills: [Skill] {
        guard let routine = team?.routine else { return [] }
        return (routine.skills as? Set<Skill> ?? []).sorted {
            $0.name ?? "" < $1.name ?? ""
        }
    }
    
    var availableSections: [String] {
        let names = allRoutineSkills.compactMap { skill in
            // Use direct property access for type safety.
            skill.sectionName
        }.map { $0.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines) }
        let unique = Array(Set(names.filter { !$0.isEmpty }))
        return unique.sorted()
    }
    
    // MARK: - Constants
    
    private static let maxFocusLength = 100
    private static let maxNotesLength = 500

    override init(coreDataService: BaseCoreDataService? = nil) {
        super.init(coreDataService: coreDataService)
    }

    func setTeam(_ team: Team) {
        self.team = team
    }
    
    // MARK: - Scoring Methods
    
    func calculateScore() async {
        guard let team = self.team else { return }
        
        isCalculatingScore = true
        
        do {
            let scoringService = ScoringService(context: context)
            let score = try await scoringService.calculateRoutineScore(for: team)
            let guidance = try await scoringService.generateScoringGuidance(for: team)
            
            await MainActor.run {
                self.calculatedScore = score?.totalScore
                self.scoringGuidance = guidance.first?.message ?? "No specific guidance available"
                self.isCalculatingScore = false
            }
        } catch {
            await MainActor.run {
                self.scoringGuidance = "Error calculating score: \(error.localizedDescription)"
                self.isCalculatingScore = false
            }
        }
    }
    
    func prepareForNewSession(defaultFocus: String? = nil) {
        sessionDate = Date()
        focus = defaultFocus ?? ""
        notes = ""
        clearError()
        
        // Reset form-specific state
        runThruType = .fullOut
        selectedSections.removeAll()
        attendanceStatuses.removeAll()
        reportedMistakes.removeAll()
        
        showingAddSession = true
        initializeAttendanceStatuses() // Initialize attendance when preparing for a new session
    }
    
    /// Checks if the form is valid
    var isFormValid: Bool {
        validateForm().isEmpty
    }
    
    /// Validates the current form data.
    /// - Returns: An array of validation error messages, empty if valid.
    func validateForm() -> [String] {
        var errors: [String] = []
        
        if focus.count > Self.maxFocusLength {
            errors.append("Focus cannot exceed \(Self.maxFocusLength) characters")
        }
        
        if notes.count > Self.maxNotesLength {
            errors.append("Notes cannot exceed \(Self.maxNotesLength) characters")
        }
        
        // Add any other validation rules here in the future.
        
        return errors
    }

    private func createSession(for team: Team) async throws {
        await performCoreDataOperationAndSave(
            operation: { [weak self] backgroundContext in
                guard let self = self else { throw PracticeSessionError.sessionContextResolutionFailed }
                
                let allAttempted = PerformanceBuilderService.buildAttemptedPerformances(
                    allRoutineSkills: allRoutineSkills,
                    runThruType: runThruType,
                    selectedSections: self.selectedSections,
                    attendance: self.attendanceStatuses
                )
                
                let mergedPerformances = PerformanceBuilderService.applyMistakes(allAttempted: allAttempted, mistakes: self.reportedMistakes)

                guard let teamInContext = backgroundContext.object(with: team.objectID) as? Team else {
                    throw PracticeSessionError.teamContextResolutionFailed
                }

                let session = PracticeSession(context: backgroundContext)
                session.id = UUID()
                session.date = self.sessionDate
                session.focus = self.focus.isEmpty ? nil : self.focus
                session.notes = self.notes.isEmpty ? nil : self.notes

                session.team = teamInContext
                session.routine = teamInContext.routine

                // Create skill performance records for every attempted skill
                try self.createSkillPerformances(from: mergedPerformances, for: session, in: backgroundContext)

                return session
            },
            onSuccess: { (session: PracticeSession) in
                self.lastCreatedSessionID = session.objectID
                self.resetForm()
                self.sessionsNeedRefresh.toggle() // Signal that the list needs to be refreshed.
            },
            onError: { [weak self] error in
                self?.setError("Error creating practice session: \(error.localizedDescription)")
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
        for performanceData in skillPerformances { // swiftlint:disable:this function_body_length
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
            skillPerformance.athleteNameSnapshot = performanceData.athlete?.name
            skillPerformance.session = session
        }
    }

    func deleteSession(_ session: PracticeSession) async throws {
        await performCoreDataOperationAndSave(
            operation: { backgroundContext in
                guard let sessionInContext = backgroundContext.object(with: session.objectID) as? PracticeSession else {
                    // If the object doesn't exist, there's nothing to delete.
                    return
                }
                backgroundContext.delete(sessionInContext)
            },
            onSuccess: { _ in
                self.sessionsNeedRefresh.toggle() // Signal that the list needs to be refreshed.
            },
            onError: { [weak self] error in
                self?.setError("Error deleting practice session: \(error.localizedDescription)")
            }
        )
    }

    // MARK: - Form Initialization and Validation
    
    func initializeAttendanceStatuses() {
        var updated: [NSManagedObjectID: AttendanceStatus] = attendanceStatuses
        for athlete in teamAthletes {
            if updated[athlete.objectID] == nil {
                updated[athlete.objectID] = AttendanceStatus.present
            }
        }
        attendanceStatuses = updated
    }

    func removeMistake(_ mistake: MistakeReport) {
        reportedMistakes.removeAll { $0.id == mistake.id }
    }
    
    func canAddMistake(_ newMistake: MistakeReport) -> Bool {
        !reportedMistakes.contains { existingMistake in
            existingMistake.skill.objectID == newMistake.skill.objectID &&
            existingMistake.athlete?.objectID == newMistake.athlete?.objectID &&
            existingMistake.stuntGroup?.objectID == newMistake.stuntGroup?.objectID
        }
    }

    // MARK: - Session Saving Orchestration
    
    func saveNewSession() async {
        guard let team = self.team, team.routine != nil else {
            setError("Cannot save session: Team or routine not set.")
            return
        }
        
        guard isFormValid else {
            setError(validateForm().joined(separator: "\n"))
            return
        }

        isSavingSession = true
        clearError()
        
        do {
            try await createSession(for: team)
            shouldDismissAddSession = true // Signal the view to dismiss
        } catch {
            setError("Failed to save session: \(error.localizedDescription)")
        }
        isSavingSession = false
    }

    // MARK: - Category Management
    
    /// Get performance data by category for a session
    func getPerformanceDataByCategory(for session: PracticeSession) -> [String: [SkillPerformance]] {
        guard let performances = session.performances?.allObjects as? [SkillPerformance] else { return [:] }
        
        return Dictionary(grouping: performances) { performance in
            performance.skill?.category?.name ?? "Unknown"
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
    func getAllCategories() -> [Category] {
        CategoryService.shared.getAllCategories() as? [Category] ?? []
    }
    
    /// Seeds performance records for all skills in a session's routine
    /// Creates hit performances for each skill based on athlete assignments and stunt group configurations
    /// - Parameters:
    ///   - session: The practice session to seed performances for
    ///   - context: The Core Data context to perform operations in
    func seedPerformances(for session: PracticeSession) async {
        await performCoreDataOperationAndSave { backgroundContext in
                guard let sessionInContext = backgroundContext.object(with: session.objectID) as? PracticeSession else {
                    throw PracticeSessionError.sessionContextResolutionFailed
                }
                PerformanceSeedingService.seedPerformances(for: sessionInContext, in: backgroundContext)
        } onError: { [weak self] error in
                self?.setError("Failed to sync assignments: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Detail View Logic
    
    /// Loads all necessary data for the `PracticeSessionDetailView`.
    /// - Parameter seedIfEmpty: If true, seeds default 'hit' performances if the session has none.
    func loadDataForDetailView(seedIfEmpty: Bool = false) async {
        guard let session = selectedSession else { return }
        
        if seedIfEmpty && (CoreDataSafetyUtils.safeGetObjects(session.performances, as: SkillPerformance.self))?.isEmpty ?? true {
            await seedPerformances(for: session)
        }

        // Build grouped skills synchronously as it's fast.
        self.detailGroupedSkills = buildGroupedSkills(for: session)
        
        // Load analytics asynchronously.
        await loadAnalyticsForDetailView(session: session)
    }
    
    /// Triggers a refresh of the detail view data, including seeding.
    func refreshDataForDetailView() async {
        guard let session = selectedSession else { return }
        await seedPerformances(for: session)
        await loadDataForDetailView()
    }
    
    private func loadAnalyticsForDetailView(session: PracticeSession) async { // Make async
        guard !detailAnalyticsCache.isLoading else { return }
        detailAnalyticsCache.isLoading = true
        
        let records = await MemoryOptimizer.processInChunksAsync([session], chunkSize: 1) { chunk in
            chunk.compactMap { $0.performanceRecords() }
        }
        
        let flattenedRecords = records.flatMap { $0 }
        let totals = PracticeAnalytics.totals(for: flattenedRecords)
        let summaries = await MemoryOptimizer.processInChunksAsync(flattenedRecords, chunkSize: 50) { chunk in
            PracticeAnalytics.summariesBySkill(for: chunk)
        }.compactMap { $0 }
        
        guard !Task.isCancelled else { return }
        
        self.detailAnalyticsCache.records = flattenedRecords
        self.detailAnalyticsCache.totals = totals
        self.detailAnalyticsCache.skillSummaries = summaries
        self.detailAnalyticsCache.isLoading = false
    }
    
    private func buildGroupedSkills(for session: PracticeSession) -> [GroupedSkillsData] {
        guard let routine = session.routine ?? session.team?.routine,
              let rawSkills = CoreDataSafetyUtils.safeGetObjects(routine.skills, as: Skill.self) else {
            return []
        }
        
        let sorted = rawSkills.sorted { lhs, rhs in
            if lhs.sectionOrder != rhs.sectionOrder {
                return lhs.sectionOrder < rhs.sectionOrder
            }
            let leftName = (lhs.sectionName ?? lhs.name ?? "").lowercased()
            let rightName = (rhs.sectionName ?? rhs.name ?? "").lowercased()
            if leftName == rightName {
                return (lhs.name ?? "") < (rhs.name ?? "")
            }
            return leftName < rightName
        }

        let groups = Dictionary(grouping: sorted) { $0.sectionName ?? "Unassigned" }

        return groups.map { key, value in
            GroupedSkillsData(name: key, skills: value.sorted { ($0.name ?? "") < ($1.name ?? "") })
        }.sorted { lhs, rhs in
            (lhs.skills.first?.sectionOrder ?? 0) < (rhs.skills.first?.sectionOrder ?? 0) ||
            (lhs.skills.first?.sectionOrder == rhs.skills.first?.sectionOrder && lhs.name < rhs.name)
        }
    }
    
    override func resetForm() {
        sessionDate = Date()
        focus = ""
        notes = ""
        runThruType = .fullOut
        selectedSections.removeAll()
        attendanceStatuses.removeAll()
        reportedMistakes.removeAll()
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
                // Directly update the overviewData object.
                self.overviewData = PracticeTrackerOverviewData(
                    isCalculating: false,
                    totals: analytics.totals,
                    sessionCount: sessions.count,
                    topSkillIssues: analytics.topSkillIssues,
                    athleteLoads: analytics.athleteLoads
                )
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
    /// Attempts to show the detail view for the most recently created session.
    /// - Returns: `true` if the session was found and the detail view is set to show, `false` otherwise.
    func showDetailForLastCreatedSession() -> Bool {
        guard let objectID = lastCreatedSessionID else { return false }
        
        do {
            if let session = try context.existingObject(with: objectID) as? PracticeSession {
                self.selectedSession = session
                self.showingSessionDetail = true
                return true
            }
        } catch {
            setError("Failed to fetch newly created session: \(error.localizedDescription)")
        }
        return false
    }
}

// MARK: - Detail View Helpers
extension PracticeTrackerViewModel {
    /// The calculated totals for the selected session's analytics.
    var detailTotals: PracticeAnalytics.Totals {
        detailAnalyticsCache.totals ?? PracticeAnalytics.Totals(
            attempts: 0, totalDeduction: 0, majorFaults: 0, hitRate: 0, averageDeduction: 0, notAttempted: 0
        )
    }

    /// The calculated skill summaries for the selected session's analytics.
    var detailSkillSummaries: [PracticeAnalytics.SkillSummary] {
        detailAnalyticsCache.skillSummaries
    }

    /// Returns the performance records for a specific skill, sorted by athlete name.
    func performances(for skill: Skill) -> [SkillPerformance] {
        guard let session = selectedSession,
              let rawPerformances = CoreDataSafetyUtils.safeGetObjects(session.performances, as: SkillPerformance.self) else {
            return []
        }
        
        return rawPerformances
            .filter { $0.skill?.objectID == skill.objectID }
            .sorted { $0.displayAthleteName < $1.displayAthleteName }
    }

    /// Returns performances that are no longer linked to a skill (archived).
    var archivedPerformances: [SkillPerformance] {
        guard let session = selectedSession,
              let rawPerformances = CoreDataSafetyUtils.safeGetObjects(session.performances, as: SkillPerformance.self) else {
            return []
        }
        
        return rawPerformances
            .filter { $0.skill == nil }
            .sorted { $0.displaySkillName < $1.displaySkillName }
    }

    /// Saves any pending changes in the managed object context.
    func saveChanges() {
        guard context.hasChanges else { return }
        do {
            try context.save()
        } catch {
            setError("Failed to save changes in detail view: \(error.localizedDescription)")
        }
    }
    
    /// Updates the session count and triggers analytics refresh
    func updateSessionCount(to newCount: Int) {
        // This method can be used to update any session count related state
        // For now, it's a placeholder that can be extended as needed
        print("Session count updated to: \(newCount)")
    }
}
