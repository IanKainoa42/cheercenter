//
//  PracticeTrackerViewModel.swift
//  CheerCenter - Unified ViewModel for Practice Tracking and Analytics
//
//  Created by Ian Richardson on 10/4/25.
//

import Combine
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

/// Helper struct for holding transient execution score state
struct ExecutionScoreState {
    var stuntBasesDeduction: Double = 0.0
    var stuntTopDeduction: Double = 0.0
    var stuntTransitionsDeduction: Double = 0.0
    var stuntSyncDeduction: Double = 0.0

    var pyramidBasesDeduction: Double = 0.0
    var pyramidTopDeduction: Double = 0.0
    var pyramidTransitionsDeduction: Double = 0.0
    var pyramidSyncDeduction: Double = 0.0

    var tossTopDeduction: Double = 0.0
    var tossBasesDeduction: Double = 0.0
    var tossHeightDeduction: Double = 0.0

    var jumpLegsDeduction: Double = 0.0
    var jumpArmsDeduction: Double = 0.0
    var jumpSyncDeduction: Double = 0.0

    var standingTumbleApproachDeduction: Double = 0.0
    var standingTumbleBodyDeduction: Double = 0.0
    var standingTumbleLandingsDeduction: Double = 0.0
    var standingTumbleSyncDeduction: Double = 0.0

    var runningTumbleApproachDeduction: Double = 0.0
    var runningTumbleBodyDeduction: Double = 0.0
    var runningTumbleLandingsDeduction: Double = 0.0
    var runningTumbleSyncDeduction: Double = 0.0
}
@MainActor
final class PracticeTrackerViewModel: ObservableObject, BaseViewModel {
    @Published var viewState = ViewState()

    // MARK: - Published Properties (from PracticeSessionViewModel)
    @Published var showingAddSession = false
    @Published var sessionDate = Date()
    @Published var focus = ""
    @Published var notes = ""
    // State for the "Add Session" form
    @Published var runThruType: RunThruType = .fullOut
    @Published var selectedSections: Set<String> = []
    @Published var sessionsNeedRefresh = false
    @Published var attendanceStatuses: [Athlete: AttendanceStatus] = [:]
    @Published var isSavingSession = false  // New property for saving state
    @Published var shouldDismissAddSession = false  // New property to signal dismissal
    @Published var reportedMistakes: [PartialMistakeReport] = []  // Changed: now stores ALL mistakes including incomplete
    @Published var excludedSkills: [Athlete: Set<Skill>] = [:]  // Athlete -> Set<Skill>
    @Published var selectedSkills: Set<Skill> = []  // New: For granular skill selection
    @Published var attemptedStuntGroups: [Skill: Set<StuntGroup>] = [:]  // Track which stunt groups attempted which skills
    @Published var lastCreatedSession: PracticeSession?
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
    @Published var executionScoreState = ExecutionScoreState()

    // MARK: - Private State
    private var analyticsTask: Task<Void, Never>?
    var team: Team?
    private var cancellables = Set<AnyCancellable>()
    private let coreDataService: BaseCoreDataService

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

    init(coreDataService: BaseCoreDataService? = nil) {
        self.coreDataService = coreDataService ?? BaseCoreDataService()
        setupSynchronization()
        setupAttendanceSync()
    }

    // MARK: - Synchronization

    private var isSyncing = false

    private func setupSynchronization() {
        // Sync Type -> Skills
        $runThruType
            .dropFirst()
            .removeDuplicates()
            .sink { [weak self] type in
                self?.syncSkills(to: type)
            }
            .store(in: &cancellables)

        // Sync Skills -> Type
        $selectedSkills
            .dropFirst()
            .removeDuplicates()
            .sink { [weak self] skills in
                self?.syncType(to: skills)
            }
            .store(in: &cancellables)
    }

    private func syncSkills(to type: RunThruType) {
        guard !isSyncing else { return }
        isSyncing = true
        defer { isSyncing = false }

        guard team?.routine != nil else { return }
        let allSkills = self.allRoutineSkills

        switch type {
        case .fullOut:
            if selectedSkills.count != allSkills.count {
                selectedSkills = Set(allSkills)
            }
        case .tumblingOnly:
            let tumblingSkills = allSkills.filter {
                SkillType.type(for: $0) == .tumbling
            }
            if selectedSkills != Set(tumblingSkills) {
                selectedSkills = Set(tumblingSkills)
            }
        case .stuntsOnly:
            // Refined filter based on definition in PerformanceBuilderService/SkillType
            let detailedStuntSkills = allSkills.filter {
                let type = SkillType.type(for: $0)
                return type == .stunting  // SkillType.type logic handles pyramids/stunts
            }
            if selectedSkills != Set(detailedStuntSkills) {
                selectedSkills = Set(detailedStuntSkills)
            }
        case .sectionsSelect:
            // Do not modify selected skills automatically
            break
        }
    }

    private func syncType(to skills: Set<Skill>) {
        guard !isSyncing else { return }
        isSyncing = true
        defer { isSyncing = false }

        let allSkills = Set(self.allRoutineSkills)

        if skills == allSkills {
            if runThruType != .fullOut {
                runThruType = .fullOut
            }
            return
        }

        let tumblingSkills = Set(allSkills.filter { SkillType.type(for: $0) == .tumbling })
        if skills == tumblingSkills {
            if runThruType != .tumblingOnly {
                runThruType = .tumblingOnly
            }
            return
        }

        let stuntSkills = Set(allSkills.filter { SkillType.type(for: $0) == .stunting })
        if skills == stuntSkills {
            if runThruType != .stuntsOnly {
                runThruType = .stuntsOnly
            }
            return
        }

        // If no preset matches, switch to sections/custom
        if runThruType != .sectionsSelect {
            runThruType = .sectionsSelect
        }
    }

    func setTeam(_ team: Team) {
        self.team = team
        // Re-sync basic state when team changes
        if runThruType == .fullOut {
            selectedSkills = Set(allRoutineSkills)
        }
    }

    // MARK: - Scoring Methods

    func calculateScore() async {
        guard let team = self.team else { return }

        await withLoading(
            operation: {
                let scoringService = ScoringService(context: self.context)
                let score = try await scoringService.calculateRoutineScore(for: team)
                let guidance = try await scoringService.generateScoringGuidance(for: team)

                await MainActor.run {
                    self.calculatedScore = score?.totalScore
                    self.scoringGuidance =
                        guidance.first?.message ?? "No specific guidance available"
                }
            },
            onError: { error in
                self.scoringGuidance = "Error calculating score: \(error.localizedDescription)"
            })
    }

    func prepareForNewSession(defaultFocus: String? = nil) {
        sessionDate = Date()
        focus = defaultFocus ?? ""
        notes = ""
        viewState.clearError()

        // Reset form-specific state
        runThruType = .fullOut
        selectedSections.removeAll()
        attendanceStatuses.removeAll()
        reportedMistakes.removeAll()
        excludedSkills.removeAll()
        // Initialize selectedSkills to all skills for Full Out
        selectedSkills = Set(allRoutineSkills)

        showingAddSession = true
        initializeAttendanceStatuses()  // Initialize attendance when preparing for a new session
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
        await withLoading(
            operation: {
                try await self.coreDataService.performInBackgroundAndSave {
                    [weak self] backgroundContext in
                    guard let self = self else {
                        throw PracticeSessionError.sessionContextResolutionFailed
                    }

                    // Map strong types to IDs for the builder service
                    let attendanceIDs = Dictionary(
                        uniqueKeysWithValues: self.attendanceStatuses.compactMap {
                            ($0.key.objectID, $0.value)
                        })

                    let excludedSkillIDs = Dictionary(
                        uniqueKeysWithValues: self.excludedSkills.compactMap {
                            ($0.key.objectID, Set($0.value.map { $0.objectID }))
                        })

                    let selectedSkillIDs = Set(self.selectedSkills.map { $0.objectID })
                    
                    let attemptedStuntGroupIDs = Dictionary(
                        uniqueKeysWithValues: self.attemptedStuntGroups.compactMap {
                            ($0.key.objectID, Set($0.value.map { $0.objectID }))
                        })

                    let allAttempted = PerformanceBuilderService.buildAttemptedPerformances(
                        allRoutineSkills: self.allRoutineSkills,
                        runThruType: self.runThruType,
                        selectedSections: self.selectedSections,
                        attendance: attendanceIDs,
                        excludedSkills: excludedSkillIDs,
                        selectedSkills: selectedSkillIDs,
                        attemptedStuntGroups: attemptedStuntGroupIDs
                    )

                    // Convert PartialMistakeReport to MistakeReport (only complete ones with skills)
                    let completedMistakes = self.reportedMistakes.compactMap {
                        $0.toMistakeReport()
                    }
                    
                    // Handle generic mistakes (without skills) separately
                    let genericMistakes = self.reportedMistakes.filter { mistake in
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
                    session.date = self.sessionDate
                    session.focus = self.focus.isEmpty ? nil : self.focus
                    session.notes = self.notes.isEmpty ? nil : self.notes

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

    func resetForm() {
        sessionDate = Date()
        focus = ""
        notes = ""
        runThruType = .fullOut
        selectedSections.removeAll()
        attendanceStatuses.removeAll()
        reportedMistakes.removeAll()
        excludedSkills.removeAll()
        selectedSkills.removeAll()
        attemptedStuntGroups.removeAll()
        showingAddSession = false
        viewState.clearError()
    }

    // MARK: - Session Creation Helpers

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

    // MARK: - Form Initialization and Validation

    func initializeAttendanceStatuses() {
        var updated: [Athlete: AttendanceStatus] = attendanceStatuses
        for athlete in teamAthletes {
            if updated[athlete] == nil {
                updated[athlete] = AttendanceStatus.present
            }
        }
        attendanceStatuses = updated
        syncAttendanceChanges()
    }
    
    // MARK: - Attendance Sync Logic
    
    /// Sets up Combine publisher to watch for attendance changes and sync stunt groups/skills
    private func setupAttendanceSync() {
        $attendanceStatuses
            .dropFirst() // Skip initial value
            .debounce(for: .milliseconds(100), scheduler: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.syncAttendanceChanges()
            }
            .store(in: &cancellables)
    }
    
    /// Syncs stunt groups and skills based on current attendance statuses
    /// - Unchecks stunt groups where any member is absent/injured
    /// - Removes skills from attemptedSkills if the athlete is absent/injured
    func syncAttendanceChanges() {
        // Sync stunt groups: remove groups with absent/injured members
        var updatedAttemptedGroups = attemptedStuntGroups
        
        for (skill, groups) in attemptedStuntGroups {
            let unavailableGroups = groups.filter { group in
                let members = getStuntGroupMembers(group)
                return !members.allSatisfy { athlete in
                    attendanceStatuses[athlete] == .present
                }
            }
            
            if !unavailableGroups.isEmpty {
                var updatedGroups = groups
                unavailableGroups.forEach { updatedGroups.remove($0) }
                // Keep empty set to distinguish "user specified but all removed" from "never specified"
                updatedAttemptedGroups[skill] = updatedGroups
            }
        }
        
        attemptedStuntGroups = updatedAttemptedGroups
        
        // Sync skills: remove skills assigned to absent/injured athletes
        let unavailableAthletes = Set(attendanceStatuses.filter { $0.value != .present }.map { $0.key })
        
        if !unavailableAthletes.isEmpty {
            var updatedSelectedSkills = selectedSkills
            
            // Remove skills assigned to unavailable athletes
            for skill in selectedSkills {
                // Check if this is an individual athlete skill (tumbling/jumping)
                if let athletesSet = skill.athletes as? Set<Athlete> {
                    let assignedAthletes = Set(athletesSet)
                    let hasUnavailableAthlete = !assignedAthletes.isDisjoint(with: unavailableAthletes)
                    
                    // If this skill is ONLY assigned to unavailable athletes, remove it
                    if hasUnavailableAthlete && assignedAthletes.isSubset(of: unavailableAthletes) {
                        updatedSelectedSkills.remove(skill)
                    }
                }
            }
            
            selectedSkills = updatedSelectedSkills
        }
    }
    
    /// Helper function to get all members of a stunt group
    private func getStuntGroupMembers(_ group: StuntGroup) -> [Athlete] {
        var members: [Athlete] = []
        if let flyer = group.flyer { members.append(flyer) }
        if let spotter = group.spotter { members.append(spotter) }
        if let mainBase = group.mainBase { members.append(mainBase) }
        if let sideBase = group.sideBase { members.append(sideBase) }
        if let frontSpot = group.frontSpot { members.append(frontSpot) }
        return members
    }

    func removeMistake(_ mistake: PartialMistakeReport) {
        reportedMistakes.removeAll { $0.id == mistake.id }
    }

    func canAddMistake(_ newMistake: PartialMistakeReport) -> Bool {
        !reportedMistakes.contains { existingMistake in
            // Compare by ID if both have skills, or by objectID if both skills are non-nil
            let skillsMatch: Bool
            if let existingSkill = existingMistake.skill, let newSkill = newMistake.skill {
                skillsMatch = existingSkill.objectID == newSkill.objectID
            } else {
                // Both nil or one nil - only match if both nil
                skillsMatch = existingMistake.skill == nil && newMistake.skill == nil
            }
            
            return skillsMatch
                && existingMistake.athlete?.objectID == newMistake.athlete?.objectID
                && existingMistake.stuntGroup?.objectID == newMistake.stuntGroup?.objectID
                && existingMistake.mistakeType == newMistake.mistakeType
        }
    }

    // MARK: - Session Saving Orchestration

    func saveNewSession() async {
        guard let team = self.team, team.routine != nil else {
            viewState.setError("Cannot save session: Team or routine not set.")
            return
        }

        guard isFormValid else {
            viewState.setError(validateForm().joined(separator: "\n"))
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

    // MARK: - Category Management

    /// Get performance data by category for a session
    func getPerformanceDataByCategory(for session: PracticeSession) -> [String: [SkillPerformance]]
    {
        guard let performances = session.performances?.allObjects as? [SkillPerformance] else {
            return [:]
        }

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
    func getAllCategories() -> [SkillCategory] {
        SkillCategoryService.shared.getAllCategories()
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

    // MARK: - Detail View Logic

    /// Loads all necessary data for the `PracticeSessionDetailView`.
    /// - Parameter seedIfEmpty: If true, seeds default 'hit' performances if the session has none.
    func loadDataForDetailView(seedIfEmpty: Bool = false) async {
        guard let session = selectedSession else { return }

        if seedIfEmpty
            && (CoreDataSafetyUtils.safeGetObjects(session.performances, as: SkillPerformance.self))?
                .isEmpty ?? true
        {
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

    private func loadAnalyticsForDetailView(session: PracticeSession) async {  // Make async
        guard !detailAnalyticsCache.isLoading else { return }
        detailAnalyticsCache.isLoading = true

        let records = await MemoryOptimizer.processInChunksAsync([session], chunkSize: 1) { chunk in
            chunk.compactMap { $0.performanceRecords() }
        }

        let flattenedRecords = records.flatMap { $0 }
        let totals = PracticeAnalytics.totals(for: flattenedRecords)
        let summaries = await MemoryOptimizer.processInChunksAsync(flattenedRecords, chunkSize: 50)
        { chunk in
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
            let rawSkills = CoreDataSafetyUtils.safeGetObjects(routine.skills, as: Skill.self)
        else {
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
            (lhs.skills.first?.sectionOrder ?? 0) < (rhs.skills.first?.sectionOrder ?? 0)
                || (lhs.skills.first?.sectionOrder == rhs.skills.first?.sectionOrder
                    && lhs.name < rhs.name)
        }
    }

    func showDetailForLastCreatedSession() -> Bool {
        guard let session = lastCreatedSession else { return false }

        // Verify the session is still valid in the context
        guard !session.isFault || session.managedObjectContext != nil else {
            viewState.setError("The created session is no longer available")
            return false
        }

        self.selectedSession = session
        self.showingSessionDetail = true
        return true
    }
}

// MARK: - Detail View Helpers
extension PracticeTrackerViewModel {
    /// The calculated totals for the selected session's analytics.
    var detailTotals: PracticeAnalytics.Totals {
        detailAnalyticsCache.totals
            ?? PracticeAnalytics.Totals(
                attempts: 0, totalDeduction: 0, majorFaults: 0, hitRate: 0, averageDeduction: 0,
                notAttempted: 0
            )
    }

    /// The calculated skill summaries for the selected session's analytics.
    var detailSkillSummaries: [PracticeAnalytics.SkillSummary] {
        detailAnalyticsCache.skillSummaries
    }

    /// Returns the performance records for a specific skill, sorted by athlete name.
    func performances(for skill: Skill) -> [SkillPerformance] {
        guard let session = selectedSession,
            let rawPerformances = CoreDataSafetyUtils.safeGetObjects(
                session.performances, as: SkillPerformance.self)
        else {
            return []
        }

        return
            rawPerformances
            .filter { $0.skill?.objectID == skill.objectID }
            .sorted { $0.displayAthleteName < $1.displayAthleteName }
    }

    /// Returns performances that are no longer linked to a skill (archived).
    var archivedPerformances: [SkillPerformance] {
        guard let session = selectedSession,
            let rawPerformances = CoreDataSafetyUtils.safeGetObjects(
                session.performances, as: SkillPerformance.self)
        else {
            return []
        }

        return
            rawPerformances
            .filter { $0.skill == nil }
            .sorted { $0.displaySkillName < $1.displaySkillName }
    }

    /// Saves any pending changes in the managed object context.
    func saveChanges() {
        guard context.hasChanges else { return }
        do {
            try context.save()
        } catch {
            viewState.setError(
                "Failed to save changes in detail view: \(error.localizedDescription)")
        }
    }

    /// Updates the session count and triggers analytics refresh
    func updateSessionCount(to newCount: Int) {
        // Note: Session count is derived from practiceSessions relationship count
        // This method exists for future extension if session count state tracking is needed
        AppLogger.debug("Session count updated to: \(newCount)", category: .business)
    }
}
