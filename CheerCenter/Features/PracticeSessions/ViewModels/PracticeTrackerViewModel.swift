//
//  PracticeTrackerViewModel.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//  Refactored by Ian Richardson on 1/9/26.
//

import Combine
import CoreData
import Foundation

/// Main coordinator ViewModel for practice tracking functionality
/// Delegates to specialized ViewModels for specific responsibilities
@MainActor
final class PracticeTrackerViewModel: ObservableObject, BaseViewModel {

    // MARK: - Published Properties

    @Published var viewState = ViewState()
    @Published var showingAddSession = false
    @Published var showingSessionDetail = false
    @Published var sessionPendingDeletion: PracticeSession?
    @Published var showingDeleteAlert = false
    @Published var isSavingSession = false
    @Published var shouldDismissAddSession = false
    @Published var sessionsNeedRefresh = false
    @Published var lastCreatedSession: PracticeSession?

    // MARK: - Child ViewModels

    private(set) var formViewModel: SessionFormViewModel
    private(set) var syncCoordinator: SessionSyncCoordinator
    private(set) var analyticsViewModel: SessionAnalyticsViewModel
    private(set) var scoringViewModel: SessionScoringViewModel

    // MARK: - Dependencies

    var team: Team?
    private let coreDataService: BaseCoreDataService

    // MARK: - Computed Properties

    var context: NSManagedObjectContext {
        coreDataService.context
    }

    // Proxy properties for convenience (exposing form state)
    var sessionDate: Date {
        get { formViewModel.sessionDate }
        set { formViewModel.sessionDate = newValue }
    }

    var focus: String {
        get { formViewModel.focus }
        set { formViewModel.focus = newValue }
    }

    var notes: String {
        get { formViewModel.notes }
        set { formViewModel.notes = newValue }
    }

    var runThruType: RunThruType {
        get { formViewModel.runThruType }
        set { formViewModel.runThruType = newValue }
    }

    var selectedSections: Set<String> {
        get { formViewModel.selectedSections }
        set { formViewModel.selectedSections = newValue }
    }

    var attendanceStatuses: [Athlete: AttendanceStatus] {
        get { formViewModel.attendanceStatuses }
        set { formViewModel.attendanceStatuses = newValue }
    }

    var reportedMistakes: [PartialMistakeReport] {
        get { formViewModel.reportedMistakes }
        set { formViewModel.reportedMistakes = newValue }
    }

    var excludedSkills: [Athlete: Set<Skill>] {
        get { formViewModel.excludedSkills }
        set { formViewModel.excludedSkills = newValue }
    }

    var selectedSkills: Set<Skill> {
        get { formViewModel.selectedSkills }
        set { formViewModel.selectedSkills = newValue }
    }

    var attemptedStuntGroups: [Skill: Set<StuntGroup>] {
        get { formViewModel.attemptedStuntGroups }
        set { formViewModel.attemptedStuntGroups = newValue }
    }

    var isFormValid: Bool {
        formViewModel.isFormValid
    }

    var teamAthletes: [Athlete] {
        formViewModel.teamAthletes
    }

    var allRoutineSkills: [Skill] {
        formViewModel.allRoutineSkills
    }

    var availableSections: [String] {
        formViewModel.availableSections
    }

    // Proxy properties for analytics
    var isCalculating: Bool {
        analyticsViewModel.isCalculating
    }

    var overviewData: PracticeTrackerOverviewData? {
        analyticsViewModel.overviewData
    }

    var detailAnalyticsCache: AnalyticsCache {
        analyticsViewModel.detailAnalyticsCache
    }

    var detailGroupedSkills: [GroupedSkillsData] {
        analyticsViewModel.detailGroupedSkills
    }

    var selectedSession: PracticeSession? {
        get { analyticsViewModel.selectedSession }
        set { analyticsViewModel.selectedSession = newValue }
    }

    var detailTotals: PracticeAnalytics.Totals {
        analyticsViewModel.detailTotals
    }

    var detailSkillSummaries: [PracticeAnalytics.SkillSummary] {
        analyticsViewModel.detailSkillSummaries
    }

    // Proxy properties for scoring
    var calculatedScore: Double? {
        scoringViewModel.calculatedScore
    }

    var scoringGuidance: String? {
        scoringViewModel.scoringGuidance
    }

    var isCalculatingScore: Bool {
        scoringViewModel.isCalculatingScore
    }

    var executionScoreState: ExecutionScoreState {
        get { scoringViewModel.executionScoreState }
        set { scoringViewModel.executionScoreState = newValue }
    }

    // MARK: - Initialization

    init(coreDataService: BaseCoreDataService? = nil) {
        self.coreDataService = coreDataService ?? BaseCoreDataService()

        // Initialize child ViewModels
        self.formViewModel = SessionFormViewModel()
        self.syncCoordinator = SessionSyncCoordinator(formViewModel: self.formViewModel)
        self.analyticsViewModel = SessionAnalyticsViewModel()
        self.scoringViewModel = SessionScoringViewModel(context: self.coreDataService.context)
    }

    // MARK: - Public Methods

    func setTeam(_ team: Team) {
        self.team = team
        formViewModel.setTeam(team)
        syncCoordinator.setTeam(team)

        // Re-sync basic state when team changes
        if formViewModel.runThruType == .fullOut {
            formViewModel.selectedSkills = Set(formViewModel.allRoutineSkills)
        }
    }

    func prepareForNewSession(defaultFocus: String? = nil) {
        formViewModel.prepareForNewSession(defaultFocus: defaultFocus)
        viewState.clearError()
        showingAddSession = true
    }

    func resetForm() {
        formViewModel.resetForm()
        showingAddSession = false
        viewState.clearError()
    }

    func validateForm() -> [String] {
        formViewModel.validateForm()
    }

    func removeMistake(_ mistake: PartialMistakeReport) {
        formViewModel.removeMistake(mistake)
    }

    func canAddMistake(_ newMistake: PartialMistakeReport) -> Bool {
        formViewModel.canAddMistake(newMistake)
    }

    func initializeAttendanceStatuses() {
        formViewModel.initializeAttendanceStatuses()
    }

    func calculateScore() async {
        guard let team = self.team else { return }
        await scoringViewModel.calculateScore(for: team)
    }

    // MARK: - Session CRUD Operations

    func saveNewSession() async {
        guard let team = self.team, team.routine != nil else {
            viewState.setError(
                PracticeSessionError.saveFailed("Cannot save session: Team or routine not set."))
            return
        }

        guard isFormValid else {
            viewState.setError(
                PracticeSessionError.saveFailed(formViewModel.validateForm().joined(separator: "\n"))
            )
            return
        }

        await withLoading(
            operation: {
                try await self.createSession(for: team)
            },
            onSuccess: { _ in
                self.shouldDismissAddSession = true  // Signal the view to dismiss
            })
    }

    func deleteSession(_ session: PracticeSession) async throws {
        await withLoading(
            operation: {
                try await self.coreDataService.performInBackgroundAndSave { backgroundContext in
                    guard
                        let sessionInContext = backgroundContext.object(with: session.objectID)
                            as? PracticeSession
                    else {
                        // If the object doesn't exist, there's nothing to delete.
                        return
                    }
                    backgroundContext.delete(sessionInContext)
                }
            },
            onSuccess: { _ in
                self.sessionsNeedRefresh.toggle()  // Signal that the list needs to be refreshed.
            })
    }

    // MARK: - Analytics Methods

    func getPerformanceDataByCategory(for session: PracticeSession) -> [String: [SkillPerformance]] {
        analyticsViewModel.getPerformanceDataByCategory(for: session)
    }

    func getHitRateByCategory(for session: PracticeSession) -> [String: Double] {
        analyticsViewModel.getHitRateByCategory(for: session)
    }

    func performances(for skill: Skill) -> [SkillPerformance] {
        analyticsViewModel.performances(for: skill)
    }

    var archivedPerformances: [SkillPerformance] {
        analyticsViewModel.archivedPerformances
    }

    func loadDataForDetailView(seedIfEmpty: Bool = false) async {
        guard let session = selectedSession else { return }

        await analyticsViewModel.loadDataForDetailView(
            session: session,
            seedIfEmpty: seedIfEmpty,
            seedPerformancesHandler: { [weak self] session in
                await self?.seedPerformances(for: session)
            }
        )
    }

    func refreshDataForDetailView() async {
        guard let session = selectedSession else { return }
        await seedPerformances(for: session)
        await loadDataForDetailView()
    }

    func showDetailForLastCreatedSession() -> Bool {
        guard let session = lastCreatedSession else { return false }

        // Verify the session is still valid in the context
        guard !session.isFault || session.managedObjectContext != nil else {
            viewState.setError(
                PracticeSessionError.saveFailed("The created session is no longer available"))
            return false
        }

        self.selectedSession = session
        self.showingSessionDetail = true
        return true
    }

    func saveChanges() {
        guard context.hasChanges else { return }
        do {
            try context.save()
        } catch {
            viewState.setError(
                PracticeSessionError.saveFailed(
                    "Failed to save changes in detail view: \(error.localizedDescription)"))
        }
    }

    func updateSessionCount(to newCount: Int) {
        // Note: Session count is derived from practiceSessions relationship count
        // This method exists for future extension if session count state tracking is needed
        AppLogger.debug("Session count updated to: \(newCount)", category: .business)
    }

    // MARK: - Category Management

    func getAllCategories() -> [SkillCategory] {
        SkillCategoryService.shared.getAllCategories()
    }

    // MARK: - Private Methods

    private func createSession(for team: Team) async throws {
        await withLoading(
            operation: {
                try await self.coreDataService.performInBackgroundAndSave {
                    [weak self] backgroundContext in
                    guard let self = self else {
                        throw PracticeSessionError.sessionContextResolutionFailed
                    }

                    // Map strong types to IDs for the builder service
                    let attendanceIDs = Dictionary(
                        uniqueKeysWithValues: self.formViewModel.attendanceStatuses.compactMap {
                            ($0.key.objectID, $0.value)
                        })

                    let excludedSkillIDs = Dictionary(
                        uniqueKeysWithValues: self.formViewModel.excludedSkills.compactMap {
                            ($0.key.objectID, Set($0.value.map { $0.objectID }))
                        })

                    let selectedSkillIDs = Set(self.formViewModel.selectedSkills.map { $0.objectID })

                    let attemptedStuntGroupIDs = Dictionary(
                        uniqueKeysWithValues: self.formViewModel.attemptedStuntGroups.compactMap {
                            ($0.key.objectID, Set($0.value.map { $0.objectID }))
                        })

                    let allAttempted = PerformanceBuilderService.buildAttemptedPerformances(
                        allRoutineSkills: self.formViewModel.allRoutineSkills,
                        runThruType: self.formViewModel.runThruType,
                        selectedSections: self.formViewModel.selectedSections,
                        attendance: attendanceIDs,
                        excludedSkills: excludedSkillIDs,
                        selectedSkills: selectedSkillIDs,
                        attemptedStuntGroups: attemptedStuntGroupIDs
                    )

                    // Convert PartialMistakeReport to MistakeReport (only complete ones with skills)
                    let completedMistakes = self.formViewModel.reportedMistakes.compactMap {
                        $0.toMistakeReport()
                    }

                    // Handle generic mistakes (without skills) separately
                    let genericMistakes = self.formViewModel.reportedMistakes.filter { mistake in
                        mistake.mistakeType != nil && mistake.skill == nil
                    }

                    let mergedPerformances = PerformanceBuilderService.applyMistakes(
                        allAttempted: allAttempted,
                        mistakes: completedMistakes,
                        genericMistakes: genericMistakes)

                    guard let teamInContext = backgroundContext.object(with: team.objectID) as? Team
                    else {
                        throw PracticeSessionError.teamContextResolutionFailed
                    }

                    let session = PracticeSession(context: backgroundContext)
                    session.id = UUID()
                    session.date = self.formViewModel.sessionDate
                    session.focus = self.formViewModel.focus.isEmpty ? nil : self.formViewModel.focus
                    session.notes = self.formViewModel.notes.isEmpty ? nil : self.formViewModel.notes

                    session.team = teamInContext
                    session.routine = teamInContext.routine

                    // Create skill performance records for every attempted skill
                    try self.createSkillPerformances(
                        from: mergedPerformances, for: session, in: backgroundContext)

                    return session
                }
            },
            onSuccess: { (session: PracticeSession) in
                self.lastCreatedSession = session
                self.resetForm()
                self.sessionsNeedRefresh.toggle()  // Signal that the list needs to be refreshed.
            })
    }

    /// Creates skill performance records from performance data
    /// - Parameters:
    ///   - skillPerformances: Array of performance data to create records from
    ///   - session: The practice session to associate performances with
    ///   - context: The Core Data context to create records in
    /// - Throws: PracticeSessionError for validation failures
    private func createSkillPerformances(
        from skillPerformances: [SkillPerformanceData], for session: PracticeSession,
        in context: NSManagedObjectContext
    ) throws {
        for performanceData in skillPerformances {  // swiftlint:disable:this function_body_length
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
                skillPerformance.stuntGroup =
                    context.object(with: stuntGroup.objectID) as? StuntGroup
            } else {
                skillPerformance.stuntGroup = nil
            }

            skillPerformance.skillNameSnapshot =
                performanceData.skill.value(forKey: "name") as? String
            skillPerformance.athleteNameSnapshot = performanceData.athlete?.name
            skillPerformance.session = session
        }
    }

    /// Seeds performance records for all skills in a session's routine
    /// Creates hit performances for each skill based on athlete assignments and stunt group configurations
    /// - Parameters:
    ///   - session: The practice session to seed performances for
    ///   - context: The Core Data context to perform operations in
    func seedPerformances(for session: PracticeSession) async {
        await withLoading(operation: {
            try await self.coreDataService.performInBackgroundAndSave { backgroundContext in
                guard
                    let sessionInContext = backgroundContext.object(with: session.objectID)
                        as? PracticeSession
                else {
                    throw PracticeSessionError.sessionContextResolutionFailed
                }
                PerformanceSeedingService.seedPerformances(
                    for: sessionInContext, in: backgroundContext)
            }
        })
    }
}
