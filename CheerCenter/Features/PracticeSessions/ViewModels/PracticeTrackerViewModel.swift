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

    var hasUnsavedChanges: Bool {
        formViewModel.hasUnsavedChanges
    }

    var teamAthletes: [Athlete] {
        formViewModel.teamAthletes
    }

    var allRoutineSkills: [Skill] {
        formViewModel.allRoutineSkills
    }

    var allStuntGroups: [StuntGroup] {
        formViewModel.allStuntGroups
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
        executionScoreState = ExecutionScoreState()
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
            seedIfEmpty: seedIfEmpty
        ) { [weak self] session in
                await self?.seedPerformances(for: session)
        }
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
        // Prepare data on MainActor to avoid thread safety issues
        // Map strong types to IDs for the builder service
        let attendanceIDs = Dictionary(
            uniqueKeysWithValues: self.formViewModel.attendanceStatuses.compactMap {
                ($0.key.objectID, $0.value)
            })

        let excludedSkillIDs = Dictionary(
            uniqueKeysWithValues: self.formViewModel.excludedSkills.compactMap {
                ($0.key.objectID, Set($0.value.lazy.map { $0.objectID }))
            })

        let selectedSkillIDs = Set(self.formViewModel.selectedSkills.lazy.map { $0.objectID })

        let attemptedStuntGroupIDs = Dictionary(
            uniqueKeysWithValues: self.formViewModel.attemptedStuntGroups.compactMap {
                ($0.key.objectID, Set($0.value.lazy.map { $0.objectID }))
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

        let sessionDate = self.formViewModel.sessionDate
        let focus = self.formViewModel.focus.isEmpty ? nil : self.formViewModel.focus
        let notes = self.formViewModel.notes.isEmpty ? nil : self.formViewModel.notes
        // Capture the entered execution score (a value type) before crossing to the
        // background context.
        let executionScore = self.executionScoreState

        await withLoading(
            operation: {
                try await self.coreDataService.performInBackgroundAndSave { backgroundContext in
                    // Create service with background context
                    let practiceSessionService = PracticeSessionService(context: backgroundContext)

                    let session = try practiceSessionService.createSessionWithPerformances(
                        for: team,
                        date: sessionDate,
                        focus: focus,
                        notes: notes,
                        performances: mergedPerformances,
                        saveChanges: false // performInBackgroundAndSave handles the save
                    )

                    // Persist the execution score sheet only when the coach actually
                    // entered deductions, so unscored sessions stay nil (empty panel)
                    // rather than showing a misleading perfect score.
                    if executionScore.hasAnyDeduction {
                        let sheet = ExecutionScoreSheet(context: backgroundContext)
                        sheet.id = UUID()
                        executionScore.apply(to: sheet)
                        session.executionScore = sheet
                    }

                    return session
                }
            },
            onSuccess: { (session: PracticeSession) in
                self.lastCreatedSession = session
                self.resetForm()
                self.sessionsNeedRefresh.toggle()  // Signal that the list needs to be refreshed.
            })
    }

    /// Seeds performance records for all skills in a session's routine
    /// Creates hit performances for each skill based on athlete assignments and stunt group configurations
    /// - Parameters:
    ///   - session: The practice session to seed performances for
    ///   - context: The Core Data context to perform operations in
    func seedPerformances(for session: PracticeSession) async {
        await withLoading {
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
        }
    }
}
