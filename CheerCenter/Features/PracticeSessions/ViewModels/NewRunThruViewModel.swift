//
//  NewRunThruViewModel.swift
//  CheerCenter
//
//  Created by Ian Richardson on 2/2/26.
//

import CheerRulesKit
import Combine
import CoreData
import Foundation

/// Represents a flagged skill during live recording
struct SkillFlag: Identifiable {
    let id = UUID()
    let skill: Skill
    var count = 1
    let timestamp = Date()
}

/// Represents a single deduction entry within a skill's issues
struct DeductionEntry: Identifiable, Equatable {
    static func == (lhs: DeductionEntry, rhs: DeductionEntry) -> Bool {
        lhs.id == rhs.id &&
        lhs.athlete?.objectID == rhs.athlete?.objectID &&
        lhs.stuntGroup?.objectID == rhs.stuntGroup?.objectID &&
        lhs.isGroupMistake == rhs.isGroupMistake &&
        lhs.mistakeType == rhs.mistakeType &&
        lhs.notes == rhs.notes
    }

    let id = UUID()
    var athlete: Athlete?
    var stuntGroup: StuntGroup?
    var isGroupMistake: Bool = false
    var mistakeType: PerformanceStatus?
    var notes: String = ""

    var isComplete: Bool {
        mistakeType != nil && (athlete != nil || stuntGroup != nil || isGroupMistake)
    }
}

/// Represents all issues for a single skill (skill-centric detail entry)
struct SkillIssueDetail: Identifiable {
    let id = UUID()
    let skillFlag: SkillFlag
    var deductions: [DeductionEntry]

    init(skillFlag: SkillFlag) {
        self.skillFlag = skillFlag
        // Pre-populate with empty deductions based on flag count
        self.deductions = (0..<skillFlag.count).map { _ in DeductionEntry() }
    }

    var skill: Skill { skillFlag.skill }
    var flagCount: Int { skillFlag.count }

    /// Number of deductions that have been filled out
    var completedCount: Int {
        var count = 0
        for deduction in deductions where deduction.isComplete { count += 1 }
        return count
    }

    /// All deductions are complete
    var isComplete: Bool {
        deductions.allSatisfy { $0.isComplete }
    }
}

/// Run-thru preset types for quick setup
enum RunThruPreset: String, CaseIterable, Identifiable {
    case fullOut = "Full Out"
    case stuntsOnly = "Stunts Only"
    case tumblingOnly = "Tumbling Only"
    case noJumps = "No Jumps"
    case custom = "Custom"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .fullOut: return "checkmark.circle.fill"
        case .stuntsOnly: return "figure.stand"
        case .tumblingOnly: return "figure.gymnastics"
        case .noJumps: return "figure.stand.line.dotted.figure.stand"
        case .custom: return "slider.horizontal.3"
        }
    }
}

/// ViewModel for the new 4-phase run-thru logging flow
@MainActor
final class NewRunThruViewModel: ObservableObject {
    // MARK: - Phase Management

    enum Phase: Int, CaseIterable {
        case setup = 0
        case liveRecording = 1
        case detailEntry = 2
        case summary = 3

        var title: String {
            switch self {
            case .setup: return "Setup"
            case .liveRecording: return "Recording"
            case .detailEntry: return "Details"
            case .summary: return "Summary"
            }
        }
    }

    @Published private(set) var currentPhase: Phase = .setup

    // MARK: - Team & Routine Data

    private weak var team: Team? {
        didSet { invalidateRoutineCaches() }
    }
    private let coreDataService: BaseCoreDataService

    // Caches for expensive computed properties
    private var _cachedAllRoutineSkills: [Skill]?
    private var _cachedTeamAthletes: [Athlete]?
    private var _cachedAutoExcludedSkills: Set<Skill>?
    private var _cachedAttemptedSkills: [Skill]?
    private var _cachedAvailableSections: [String]?
    private var _cachedGroupedAttemptedSkills: [String: [Skill]]?
    private var _cachedSkillsBySection: [String: [Skill]]?

    var routine: Routine? {
        team?.routine
    }

    var allRoutineSkills: [Skill] {
        if let cached = _cachedAllRoutineSkills { return cached }
        guard let routine = team?.routine else { return [] }
        let skills = (routine.skills as? Set<Skill> ?? [])
            .sorted { ($0.sectionOrder, $0.displayOrder) < ($1.sectionOrder, $1.displayOrder) }
        _cachedAllRoutineSkills = skills
        return skills
    }

    var teamAthletes: [Athlete] {
        if let cached = _cachedTeamAthletes { return cached }
        guard let team = self.team else { return [] }
        let athletes = (team.athletes as? Set<Athlete> ?? [])
            .sorted { ($0.name ?? "") < ($1.name ?? "") }
        _cachedTeamAthletes = athletes
        return athletes
    }

    // MARK: - Phase 1: Setup State

    @Published var selectedPreset: RunThruPreset = .fullOut
    @Published var selectedSkills: Set<Skill> = [] {
        didSet {
            _cachedAttemptedSkills = nil
            _cachedGroupedAttemptedSkills = nil
        }
    }

    @Published var athleteAvailability: [Athlete: AttendanceStatus] = [:] {
        didSet {
            _cachedAutoExcludedSkills = nil
            _cachedAttemptedSkills = nil
            _cachedGroupedAttemptedSkills = nil
        }
    }

    @Published var expandedSections: Set<String> = []

    /// Skills that are auto-excluded because their assigned athlete(s) are out
    var autoExcludedSkills: Set<Skill> {
        if let cached = _cachedAutoExcludedSkills { return cached }

        let unavailableAthletes = Set(
            athleteAvailability
                .filter { !$0.value.isAvailableForAttempt }
                .map { $0.key }
        )

        guard !unavailableAthletes.isEmpty else {
            _cachedAutoExcludedSkills = []
            return []
        }

        var excluded: Set<Skill> = []
        for skill in allRoutineSkills {
            // Check direct athlete assignments
            if let athletes = skill.athletes as? Set<Athlete> {
                if !athletes.isEmpty && athletes.isSubset(of: unavailableAthletes) {
                    excluded.insert(skill)
                    continue
                }
            }

            // Check stunt group assignments - exclude if ANY member is unavailable
            if let stuntGroups = skill.stuntGroups as? Set<StuntGroup> {
                for group in stuntGroups {
                    // Optimization: Check positions directly to avoid creating intermediate Sets via group.allAthletes
                    if let flyer = group.flyer, unavailableAthletes.contains(flyer) {
                        excluded.insert(skill)
                        break
                    }
                    if let mainBase = group.mainBase, unavailableAthletes.contains(mainBase) {
                        excluded.insert(skill)
                        break
                    }
                    if let sideBase = group.sideBase, unavailableAthletes.contains(sideBase) {
                        excluded.insert(skill)
                        break
                    }
                    if let frontSpot = group.frontSpot, unavailableAthletes.contains(frontSpot) {
                        excluded.insert(skill)
                        break
                    }
                    if let spotter = group.spotter, unavailableAthletes.contains(spotter) {
                        excluded.insert(skill)
                        break
                    }
                }
            }
        }
        _cachedAutoExcludedSkills = excluded
        return excluded
    }

    /// Skills that will actually be attempted (selected minus auto-excluded)
    var attemptedSkills: [Skill] {
        if let cached = _cachedAttemptedSkills { return cached }
        let excluded = autoExcludedSkills
        let attempts = allRoutineSkills.filter {
            selectedSkills.contains($0) && !excluded.contains($0)
        }
        _cachedAttemptedSkills = attempts
        return attempts
    }

    /// Available sections in the routine
    var availableSections: [String] {
        if let cached = _cachedAvailableSections { return cached }
        // ⚡ Bolt: Use .lazy.compactMap to consolidate filtering and trimming into a single pass,
        // eliminating intermediate array allocations.
        let names = allRoutineSkills.lazy.compactMap { skill -> String? in
            let trimmed = skill.sectionName?.trimmingCharacters(in: .whitespacesAndNewlines)
            return (trimmed?.isEmpty == false) ? trimmed : nil
        }
        let sections = Set(names).sorted()
        _cachedAvailableSections = sections
        return sections
    }

    /// Skills grouped by section
    func skills(inSection section: String) -> [Skill] {
        // Use cached skillsBySection if available
        if _cachedSkillsBySection == nil {
            _cachedSkillsBySection = Dictionary(grouping: allRoutineSkills) {
                ($0.sectionName ?? "")
            }
        }
        return _cachedSkillsBySection?[section] ?? []
    }

    /// Attempted skills grouped by section name (trimmed) for efficient display
    var groupedAttemptedSkills: [String: [Skill]] {
        if let cached = _cachedGroupedAttemptedSkills { return cached }

        // ⚡ Bolt: Single pass aggregation instead of Dictionary(grouping:)
        var grouped: [String: [Skill]] = [:]
        for skill in attemptedSkills {
            let key = (skill.sectionName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            var list = grouped[key] ?? []
            list.append(skill)
            grouped[key] = list
        }

        _cachedGroupedAttemptedSkills = grouped
        return grouped
    }

    // MARK: - Phase 2: Live Recording State

    @Published var skillFlags: [SkillFlag] = [] {
        didSet {
            recalculateFlagCounts()
        }
    }
    @Published var recordingStartTime: Date?
    @Published var recordingEndTime: Date?

    // ⚡ Bolt: Cache for O(1) flag lookups
    // swiftlint:disable:next nsmanagedobjectid
    private var _cachedFlagCounts: [NSManagedObjectID: Int] = [:]

    private func recalculateFlagCounts() {
        // swiftlint:disable:next nsmanagedobjectid
        var counts: [NSManagedObjectID: Int] = [:]
        for flag in skillFlags {
            counts[flag.skill.objectID] = flag.count
        }
        _cachedFlagCounts = counts
    }

    /// Get flag count for a specific skill
    func flagCount(for skill: Skill) -> Int {
        _cachedFlagCounts[skill.objectID] ?? 0
    }

    /// Check if a skill is flagged
    func isFlagged(_ skill: Skill) -> Bool {
        (_cachedFlagCounts[skill.objectID] ?? 0) > 0
    }

    /// Check if a skill is excluded (athlete out or not selected)
    func isExcluded(_ skill: Skill) -> Bool {
        !selectedSkills.contains(skill) || autoExcludedSkills.contains(skill)
    }

    // MARK: - Phase 3: Detail Entry State (Skill-Centric)

    @Published var skillIssues: [SkillIssueDetail] = []
    @Published var currentSkillIndex: Int = 0

    var currentSkillIssue: SkillIssueDetail? {
        guard currentSkillIndex >= 0, currentSkillIndex < skillIssues.count else { return nil }
        return skillIssues[currentSkillIndex]
    }

    var detailEntryProgress: (current: Int, total: Int) {
        (currentSkillIndex + 1, skillIssues.count)
    }

    var allDetailsComplete: Bool {
        skillIssues.allSatisfy { $0.isComplete }
    }

    /// Total number of deductions across all skills
    var totalDeductionCount: Int {
        skillIssues.reduce(0) { $0 + $1.flagCount }
    }

    /// Number of completed deductions across all skills
    var completedDeductionCount: Int {
        skillIssues.reduce(0) { $0 + $1.completedCount }
    }

    /// Athletes assigned to the current skill (for selection)
    func athletesForCurrentSkill() -> [Athlete] {
        guard let issue = currentSkillIssue else { return [] }
        let skill = issue.skill

        return DeductionLogic.availableAthletes(
            from: teamAthletes,
            filterBy: skill,
            filterBy: nil,
            attendanceFilter: { [weak self] athlete in
                self?.athleteAvailability[athlete]?.isAvailableForAttempt ?? true
            }
        )
    }

    /// Stunt groups assigned to the current skill
    func stuntGroupsForCurrentSkill() -> [StuntGroup] {
        guard let issue = currentSkillIssue else { return [] }
        let skill = issue.skill
        // Use the skill's assigned groups as the base set
        let candidateGroups = Array(skill.stuntGroups as? Set<StuntGroup> ?? [])

        return DeductionLogic.availableStuntGroups(
            from: candidateGroups,
            filterBy: skill,
            attendanceFilter: { [weak self] athlete in
                self?.athleteAvailability[athlete]?.isAvailableForAttempt ?? true
            }
        )
    }

    // MARK: - Phase 4: Summary State

    struct SummaryData {
        let hitCount: Int
        let totalAttempts: Int
        let hitPercentage: Double
        let sectionBreakdown: [(section: String, hits: Int, attempts: Int)]
        let totalDeduction: Double
        let problems: [ProblemSummary]
    }

    struct ProblemSummary: Identifiable {
        let id = UUID()
        let skillName: String
        let athleteName: String?
        let stuntGroupName: String?
        let mistakeType: PerformanceStatus
        let deduction: Double
    }

    var summaryData: SummaryData {
        calculateSummary()
    }

    // MARK: - Initialization

    init(team: Team? = nil, coreDataService: BaseCoreDataService? = nil) {
        self.team = team
        self.coreDataService = coreDataService ?? BaseCoreDataService()
        initializeState()
    }

    func setTeam(_ team: Team) {
        self.team = team
        _cachedAllRoutineSkills = nil
        _cachedTeamAthletes = nil
        _cachedAvailableSections = nil
        _cachedSkillsBySection = nil
        initializeState()
    }

    // MARK: - Phase Navigation

    func proceedToLiveRecording() {
        guard currentPhase == .setup else { return }
        recordingStartTime = Date()
        currentPhase = .liveRecording
    }

    func finishRecording() {
        guard currentPhase == .liveRecording else { return }
        recordingEndTime = Date()
        buildSkillIssues()
        currentPhase = skillIssues.isEmpty ? .summary : .detailEntry
    }

    func proceedToSummary() {
        guard currentPhase == .detailEntry else { return }
        currentPhase = .summary
    }

    func goBack() {
        switch currentPhase {
        case .setup:
            break  // Can't go back from setup
        case .liveRecording:
            currentPhase = .setup
        case .detailEntry:
            currentPhase = .liveRecording
        case .summary:
            currentPhase = .detailEntry
        }
    }

    // MARK: - Phase 1: Setup Actions

    func selectPreset(_ preset: RunThruPreset) {
        selectedPreset = preset
        applyPreset(preset)
    }

    func toggleSkill(_ skill: Skill) {
        if selectedSkills.contains(skill) {
            selectedSkills.remove(skill)
        } else {
            selectedSkills.insert(skill)
        }
        updatePresetFromSelection()
    }

    func toggleSection(_ section: String) {
        let sectionSkills = skills(inSection: section)
        let allSelected = sectionSkills.allSatisfy { selectedSkills.contains($0) }

        if allSelected {
            sectionSkills.forEach { selectedSkills.remove($0) }
        } else {
            sectionSkills.forEach { selectedSkills.insert($0) }
        }
        updatePresetFromSelection()
    }

    func setAthleteAvailability(_ athlete: Athlete, status: AttendanceStatus) {
        athleteAvailability[athlete] = status
    }

    // MARK: - Phase 2: Live Recording Actions

    func flagSkill(_ skill: Skill) {
        guard !isExcluded(skill) else { return }

        if let index = skillFlags.firstIndex(where: { $0.skill.objectID == skill.objectID }) {
            skillFlags[index].count += 1
        } else {
            skillFlags.append(SkillFlag(skill: skill))
        }
    }

    func unflagSkill(_ skill: Skill) {
        if let index = skillFlags.firstIndex(where: { $0.skill.objectID == skill.objectID }) {
            if skillFlags[index].count > 1 {
                skillFlags[index].count -= 1
            } else {
                skillFlags.remove(at: index)
            }
        }
    }

    // MARK: - Phase 3: Detail Entry Actions (Skill-Centric)

    /// Update a specific deduction entry for the current skill
    func updateDeduction(
        at deductionIndex: Int,
        athlete: Athlete? = nil,
        stuntGroup: StuntGroup? = nil,
        isGroupMistake: Bool? = nil,
        mistakeType: PerformanceStatus? = nil,
        notes: String? = nil
    ) {
        guard currentSkillIndex >= 0, currentSkillIndex < skillIssues.count else { return }
        guard deductionIndex >= 0, deductionIndex < skillIssues[currentSkillIndex].deductions.count
        else { return }

        if let athlete = athlete {
            skillIssues[currentSkillIndex].deductions[deductionIndex].athlete = athlete
            skillIssues[currentSkillIndex].deductions[deductionIndex].stuntGroup = nil
            skillIssues[currentSkillIndex].deductions[deductionIndex].isGroupMistake = false
        }
        if let stuntGroup = stuntGroup {
            skillIssues[currentSkillIndex].deductions[deductionIndex].stuntGroup = stuntGroup
            skillIssues[currentSkillIndex].deductions[deductionIndex].athlete = nil
            skillIssues[currentSkillIndex].deductions[deductionIndex].isGroupMistake = false
        }
        if let isGroupMistake = isGroupMistake {
            skillIssues[currentSkillIndex].deductions[deductionIndex].isGroupMistake =
                isGroupMistake
            if isGroupMistake {
                skillIssues[currentSkillIndex].deductions[deductionIndex].athlete = nil
                skillIssues[currentSkillIndex].deductions[deductionIndex].stuntGroup = nil
            }
        }
        if let mistakeType = mistakeType {
            skillIssues[currentSkillIndex].deductions[deductionIndex].mistakeType = mistakeType
        }
        if let notes = notes {
            skillIssues[currentSkillIndex].deductions[deductionIndex].notes = notes
        }
    }

    /// Copy deduction details from the previous entry (for repetitive errors)
    func copyPreviousDeduction(at deductionIndex: Int) {
        guard currentSkillIndex >= 0, currentSkillIndex < skillIssues.count else { return }
        guard deductionIndex > 0, deductionIndex < skillIssues[currentSkillIndex].deductions.count
        else { return }

        let previous = skillIssues[currentSkillIndex].deductions[deductionIndex - 1]

        // Copy relevant fields
        skillIssues[currentSkillIndex].deductions[deductionIndex].athlete = previous.athlete
        skillIssues[currentSkillIndex].deductions[deductionIndex].stuntGroup = previous.stuntGroup
        skillIssues[currentSkillIndex].deductions[deductionIndex].isGroupMistake =
            previous.isGroupMistake
        skillIssues[currentSkillIndex].deductions[deductionIndex].mistakeType = previous.mistakeType
        skillIssues[currentSkillIndex].deductions[deductionIndex].notes = previous.notes
    }

    /// Add an additional deduction to the current skill (if user realizes they need more)
    func addDeductionToCurrentSkill() {
        guard currentSkillIndex >= 0, currentSkillIndex < skillIssues.count else { return }

        // Smart default: If there's a previous deduction, pre-fill common fields
        var newDeduction = DeductionEntry()
        if let lastDeduction = skillIssues[currentSkillIndex].deductions.last {
            newDeduction.athlete = lastDeduction.athlete
            newDeduction.stuntGroup = lastDeduction.stuntGroup
            newDeduction.isGroupMistake = lastDeduction.isGroupMistake
            // Note: We intentionally don't copy mistakeType or notes as those are likely different
        }

        skillIssues[currentSkillIndex].deductions.append(newDeduction)
    }

    /// Remove a deduction from the current skill (minimum 1 must remain)
    func removeDeduction(at deductionIndex: Int) {
        guard currentSkillIndex >= 0, currentSkillIndex < skillIssues.count else { return }
        guard skillIssues[currentSkillIndex].deductions.count > 1 else { return }
        guard deductionIndex >= 0, deductionIndex < skillIssues[currentSkillIndex].deductions.count
        else { return }
        skillIssues[currentSkillIndex].deductions.remove(at: deductionIndex)
    }

    func nextSkill() {
        if currentSkillIndex < skillIssues.count - 1 {
            currentSkillIndex += 1
        }
    }

    func previousSkill() {
        if currentSkillIndex > 0 {
            currentSkillIndex -= 1
        }
    }

    func skipCurrentSkill() {
        // Mark all deductions as group mistakes with multipleIssues type
        guard currentSkillIndex >= 0, currentSkillIndex < skillIssues.count else { return }
        for i in 0..<skillIssues[currentSkillIndex].deductions.count {
            skillIssues[currentSkillIndex].deductions[i].mistakeType = .multipleIssues
            skillIssues[currentSkillIndex].deductions[i].isGroupMistake = true
        }
        nextSkill()
    }

    func removeCurrentSkillIssue() {
        guard currentSkillIndex >= 0, currentSkillIndex < skillIssues.count else { return }

        let issue = skillIssues[currentSkillIndex]
        skillFlags.removeAll { $0.id == issue.skillFlag.id }
        skillIssues.remove(at: currentSkillIndex)

        if skillIssues.isEmpty {
            currentPhase = .summary
        } else if currentSkillIndex >= skillIssues.count {
            currentSkillIndex = skillIssues.count - 1
        }
    }

    // MARK: - Helper for Copying Deductions

    var canCopyPreviousDeductions: Bool {
        guard currentSkillIndex > 0 else { return false }
        let previousIndex = currentSkillIndex - 1
        guard previousIndex < skillIssues.count else { return false }
        // ⚡ Bolt: Use .contains instead of .filter {}.isEmpty for O(1) early exit and to avoid intermediate array allocation
        return skillIssues[previousIndex].deductions.contains { $0.isComplete }
    }

    func copyPreviousDeductions() {
        guard canCopyPreviousDeductions else { return }
        let previousIndex = currentSkillIndex - 1
        let previousDeductions = skillIssues[previousIndex].deductions.filter { $0.isComplete }

        // Create deep copies with new IDs
        let copies = previousDeductions.map { original -> DeductionEntry in
            var copy = DeductionEntry()
            copy.athlete = original.athlete
            copy.stuntGroup = original.stuntGroup
            copy.isGroupMistake = original.isGroupMistake
            copy.mistakeType = original.mistakeType
            copy.notes = original.notes
            return copy
        }

        // If current skill has only one empty deduction, replace it
        if skillIssues[currentSkillIndex].deductions.count == 1
            && !skillIssues[currentSkillIndex].deductions[0].isComplete
        {
            skillIssues[currentSkillIndex].deductions = copies
        } else {
            skillIssues[currentSkillIndex].deductions.append(contentsOf: copies)
        }
    }

    // MARK: - Save Session

    func saveSession() async throws -> PracticeSession {
        guard let team = self.team else {
            throw PracticeSessionError.saveFailed("No team set")
        }

        // Build performance data from flagged details
        let performances = buildPerformanceData()

        return try await coreDataService.performInBackgroundAndSave { backgroundContext in
            let service = PracticeSessionService(context: backgroundContext)
            return try service.createSessionWithPerformances(
                for: team,
                date: self.recordingStartTime ?? Date(),
                focus: nil,
                notes: nil,
                performances: performances,
                saveChanges: false
            )
        }
    }

    // MARK: - Reset

    func reset() {
        currentPhase = .setup
        skillFlags.removeAll()
        skillIssues.removeAll()
        currentSkillIndex = 0
        recordingStartTime = nil
        recordingEndTime = nil
        _cachedAllRoutineSkills = nil
        _cachedSkillsBySection = nil
        initializeState()
    }

    // MARK: - Private Helpers

    private func invalidateRoutineCaches() {
        _cachedAllRoutineSkills = nil
        _cachedTeamAthletes = nil
        _cachedAutoExcludedSkills = nil
        _cachedAttemptedSkills = nil
        _cachedAvailableSections = nil
        _cachedGroupedAttemptedSkills = nil
        _cachedSkillsBySection = nil
    }

    private func initializeState() {
        // Initialize athlete availability
        for athlete in teamAthletes where athleteAvailability[athlete] == nil {
            athleteAvailability[athlete] = .present
        }

        // Apply full out preset by default
        applyPreset(.fullOut)
    }

    private func applyPreset(_ preset: RunThruPreset) {
        switch preset {
        case .fullOut:
            selectedSkills = Set(allRoutineSkills)

        case .stuntsOnly:
            selectedSkills = Set(
                allRoutineSkills.filter { skill in
                    let section = skill.sectionName ?? ""
                    return section.localizedCaseInsensitiveContains("stunt") || section.localizedCaseInsensitiveContains("pyramid")
                        || section.localizedCaseInsensitiveContains("toss")
                })

        case .tumblingOnly:
            selectedSkills = Set(
                allRoutineSkills.filter { skill in
                    let section = skill.sectionName ?? ""
                    return section.localizedCaseInsensitiveContains("tumbling") || section.localizedCaseInsensitiveContains("tumble")
                })

        case .noJumps:
            selectedSkills = Set(
                allRoutineSkills.filter { skill in
                    let section = skill.sectionName ?? ""
                    return !section.localizedCaseInsensitiveContains("jump")
                })

        case .custom:
            break  // Don't change selection for custom
        }
    }

    private func updatePresetFromSelection() {
        // Check if current selection matches any preset
        let fullOutSkills = Set(allRoutineSkills)
        let stuntsOnlySkills = Set(
            allRoutineSkills.filter { skill in
                let section = skill.sectionName ?? ""
                return section.localizedCaseInsensitiveContains("stunt") || section.localizedCaseInsensitiveContains("pyramid")
                    || section.localizedCaseInsensitiveContains("toss")
            })
        let tumblingOnlySkills = Set(
            allRoutineSkills.filter { skill in
                let section = skill.sectionName ?? ""
                return section.localizedCaseInsensitiveContains("tumbling") || section.localizedCaseInsensitiveContains("tumble")
            })
        let noJumpsSkills = Set(
            allRoutineSkills.filter { skill in
                let section = skill.sectionName ?? ""
                return !section.localizedCaseInsensitiveContains("jump")
            })

        if selectedSkills == fullOutSkills {
            selectedPreset = .fullOut
        } else if selectedSkills == stuntsOnlySkills {
            selectedPreset = .stuntsOnly
        } else if selectedSkills == tumblingOnlySkills {
            selectedPreset = .tumblingOnly
        } else if selectedSkills == noJumpsSkills {
            selectedPreset = .noJumps
        } else {
            selectedPreset = .custom
        }
    }

    private func buildSkillIssues() {
        skillIssues.removeAll()
        currentSkillIndex = 0

        // Create a SkillIssueDetail for each flagged skill (one screen per skill)
        for flag in skillFlags {
            skillIssues.append(SkillIssueDetail(skillFlag: flag))
        }
    }

    private func calculateSummary() -> SummaryData {
        let attempted = attemptedSkills
        let totalAttempts = attempted.count
        let flaggedSkillIDs = Set(skillFlags.lazy.map { $0.skill.objectID })

        // ⚡ Bolt: Consolidate multiple independent O(N) collection traversals into a single pass
        var hitCount = 0
        var sectionStats: [String: (hits: Int, attempts: Int)] = [:]

        for skill in attempted {
            let isHit = !flaggedSkillIDs.contains(skill.objectID)
            if isHit {
                hitCount += 1
            }

            let sectionName = (skill.sectionName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if !sectionName.isEmpty {
                var stats = sectionStats[sectionName] ?? (hits: 0, attempts: 0)
                stats.attempts += 1
                if isHit {
                    stats.hits += 1
                }
                sectionStats[sectionName] = stats
            }
        }

        let hitPercentage = totalAttempts > 0 ? Double(hitCount) / Double(totalAttempts) * 100 : 0

        // Section breakdown
        var sectionBreakdown: [(section: String, hits: Int, attempts: Int)] = []
        for section in availableSections {
            if let stats = sectionStats[section] {
                sectionBreakdown.append((section: section, hits: stats.hits, attempts: stats.attempts))
            }
        }

        // Calculate total deduction from all deductions across all skill issues
        var totalDeduction = 0.0
        var problems: [ProblemSummary] = []

        for issue in skillIssues {
            for deduction in issue.deductions {
                if let mistakeType = deduction.mistakeType {
                    totalDeduction += mistakeType.recommendedDeduction
                    problems.append(
                        ProblemSummary(
                            skillName: issue.skill.name ?? "Unknown Skill",
                            athleteName: deduction.athlete?.name,
                            stuntGroupName: deduction.stuntGroup?.name,
                            mistakeType: mistakeType,
                            deduction: mistakeType.recommendedDeduction
                        ))
                }
            }
        }

        return SummaryData(
            hitCount: hitCount,
            totalAttempts: totalAttempts,
            hitPercentage: hitPercentage,
            sectionBreakdown: sectionBreakdown,
            totalDeduction: totalDeduction,
            problems: problems
        )
    }

    private func buildPerformanceData() -> [SkillPerformanceData] {
        var performances: [SkillPerformanceData] = []

        // Add hits for all attempted skills that weren't flagged
        let attempted = attemptedSkills

        // ⚡ Bolt: Use a dictionary for O(1) lookup of issues, avoiding O(N*M) nested loop
        let issuesMap = Dictionary(skillIssues.map { ($0.skill.objectID, $0) }, uniquingKeysWith: { first, _ in first })

        for skill in attempted {
            if let issue = issuesMap[skill.objectID] {
                // Find the skill issue and add all deductions as mistakes
                for deduction in issue.deductions {
                    performances.append(
                        SkillPerformanceData(
                            skill: skill,
                            athlete: deduction.athlete,
                            stuntGroup: deduction.stuntGroup,
                            status: deduction.mistakeType ?? .multipleIssues,
                            deduction: deduction.mistakeType?.recommendedDeduction ?? 0,
                            notes: deduction.notes
                        ))
                }
            } else {
                // Add as a hit
                performances.append(
                    SkillPerformanceData(
                        skill: skill,
                        status: .hit
                    ))
            }
        }

        return performances
    }
}
