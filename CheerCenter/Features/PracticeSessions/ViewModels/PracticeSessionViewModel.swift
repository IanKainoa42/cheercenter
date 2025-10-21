//
//  PracticeSessionViewModel.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation

/// Custom error types for practice session operations
enum PracticeSessionError: LocalizedError {
    case invalidDeduction(Double)
    case teamContextResolutionFailed
    case sessionContextResolutionFailed
    
    var errorDescription: String? {
        switch self {
        case .invalidDeduction(let value):
            return "Invalid deduction value: \(value). Deduction must be >= 0."
        case .teamContextResolutionFailed:
            return "Unable to resolve team context"
        case .sessionContextResolutionFailed:
            return "Unable to resolve session context"
        }
    }
}

/// Key for tracking unique skill performance combinations to avoid duplicates during seeding
private struct PerformanceKey: Hashable {
    let skillID: NSManagedObjectID?
    let athleteID: NSManagedObjectID?
    let stuntGroupID: NSManagedObjectID?
}

@MainActor
final class PracticeSessionViewModel: BaseViewModelImpl {
    @Published var showingAddSession = false
    @Published var sessionDate = Date()
    @Published var focus = ""
    @Published var notes = ""
    @Published var lastCreatedSessionID: NSManagedObjectID?
    
    // MARK: - Constants
    
    private static let maxFocusLength = 100
    private static let maxNotesLength = 500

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

    /// Creates a new practice session with current form data
    /// - Parameters:
    ///   - team: The team to create the session for
    ///   - context: The Core Data context to create the session in
    func createSession(for team: Team, context: NSManagedObjectContext) async {
        await createSession(
            for: team,
            context: context,
            sessionDate: sessionDate,
            skillPerformances: [],
            focus: focus,
            notes: notes
        )
    }
    
    func createSession(
        for team: Team,
        context: NSManagedObjectContext,
        sessionDate: Date,
        skillPerformances: [SkillPerformanceData],
        focus: String = "",
        notes: String = ""
    ) async {
        await performCoreDataOperationAndSave(
            operation: { backgroundContext in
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
                try self.createSkillPerformances(from: skillPerformances, for: session, in: backgroundContext)

                return session
            },
            onSuccess: { session in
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

    func deleteSession(_ session: PracticeSession, context: NSManagedObjectContext) async {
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
        return CategoryService.shared.getAllCategories()
    }
    
    /// Seeds performance records for all skills in a session's routine
    /// Creates hit performances for each skill based on athlete assignments and stunt group configurations
    /// - Parameters:
    ///   - session: The practice session to seed performances for
    ///   - context: The Core Data context to perform operations in
    func seedPerformances(for session: PracticeSession, context: NSManagedObjectContext) async {
        await performCoreDataOperationAndSave(
            operation: { backgroundContext in
                guard let sessionInContext = backgroundContext.object(with: session.objectID) as? PracticeSession else { 
                    throw PracticeSessionError.sessionContextResolutionFailed
                }
                self.seedPerformancesForSession(sessionInContext, in: backgroundContext)
            }
        )
    }

    // MARK: - Seeding Helpers
    
    /// Seeds performance records for all skills in a session's routine
    /// Handles both individual skills and stunt/toss skills with different assignment patterns
    /// - Parameters:
    ///   - session: The practice session to seed performances for
    ///   - context: The Core Data context to perform operations in
    private func seedPerformancesForSession(_ session: PracticeSession, in context: NSManagedObjectContext) {
        guard let team = session.team,
              let routine = session.routine ?? team.routine,
              let routineSkills = routine.skills as? Set<Skill> else { return }

        let existingPerformances = (session.performances as? Set<SkillPerformance>) ?? []
        updatePerformanceSnapshots(existingPerformances)
        var lookup = buildExistingPerformanceLookup(existingPerformances)

        for skill in routineSkills {
            if isStuntOrToss(skill) {
                seedStuntOrToss(skill: skill, session: session, lookup: &lookup, context: context)
            } else {
                seedIndividual(skill: skill, session: session, lookup: &lookup, context: context)
            }
        }
    }

    private func updatePerformanceSnapshots(_ performances: Set<SkillPerformance>) {
        for performance in performances {
            if let skillName = performance.skill?.value(forKey: "name") as? String, 
               performance.skillNameSnapshot != skillName {
                performance.skillNameSnapshot = skillName
            }
            if let athleteName = performance.athlete?.value(forKey: "name") as? String, 
               performance.athleteNameSnapshot != athleteName {
                performance.athleteNameSnapshot = athleteName
            }
        }
    }

    /// Builds a lookup set of existing performance keys to avoid duplicates
    /// - Parameter performances: Set of existing skill performances
    /// - Returns: Set of performance keys for duplicate checking
    private func buildExistingPerformanceLookup(_ performances: Set<SkillPerformance>) -> Set<PerformanceKey> {
        Set(performances.compactMap { performance in
            guard let skillID = performance.skill?.objectID else { return nil }
            return PerformanceKey(
                skillID: skillID,
                athleteID: performance.athlete?.objectID,
                stuntGroupID: performance.stuntGroup?.objectID
            )
        })
    }

    /// Determines if a skill is a stunt or toss skill based on its name
    /// - Parameter skill: The skill to check
    /// - Returns: True if the skill is a stunt or toss skill
    private func isStuntOrToss(_ skill: Skill) -> Bool {
        let skillName = skill.value(forKey: "name") as? String ?? ""
        return OfficialSkillsData.shared.isStuntSkill(skillName) || OfficialSkillsData.shared.isTossSkill(skillName)
    }

    private func seedStuntOrToss(
        skill: Skill,
        session: PracticeSession,
        lookup: inout Set<PerformanceKey>,
        context: NSManagedObjectContext
    ) {
        if let stuntGroups = skill.stuntGroups as? Set<StuntGroup>, !stuntGroups.isEmpty {
            for stuntGroup in stuntGroups {
                let key = PerformanceKey(skillID: skill.objectID, athleteID: nil, stuntGroupID: stuntGroup.objectID)
                if !lookup.contains(key) {
                    createHitPerformance(skill: skill, athlete: nil, stuntGroup: stuntGroup, session: session, context: context)
                    lookup.insert(key)
                }
            }
        } else {
            let key = PerformanceKey(skillID: skill.objectID, athleteID: nil, stuntGroupID: nil)
            if !lookup.contains(key) {
                createHitPerformance(skill: skill, athlete: nil, stuntGroup: nil, session: session, context: context)
                lookup.insert(key)
            }
        }
    }

    private func seedIndividual(
        skill: Skill,
        session: PracticeSession,
        lookup: inout Set<PerformanceKey>,
        context: NSManagedObjectContext
    ) {
        let assignedAthletes = (skill.athletes as? Set<Athlete>) ?? []
        if assignedAthletes.isEmpty {
            let key = PerformanceKey(skillID: skill.objectID, athleteID: nil, stuntGroupID: nil)
            if !lookup.contains(key) {
                createHitPerformance(skill: skill, athlete: nil, stuntGroup: nil, session: session, context: context)
                lookup.insert(key)
            }
        } else {
            for athlete in assignedAthletes {
                let key = PerformanceKey(skillID: skill.objectID, athleteID: athlete.objectID, stuntGroupID: nil)
                if !lookup.contains(key) {
                    createHitPerformance(skill: skill, athlete: athlete, stuntGroup: nil, session: session, context: context)
                    lookup.insert(key)
                }
            }
        }
    }

    /// Creates a hit performance record for seeding purposes
    /// - Parameters:
    ///   - skill: The skill being performed
    ///   - athlete: The athlete performing the skill (nil for team skills)
    ///   - stuntGroup: The stunt group for the skill (nil for individual skills)
    ///   - session: The practice session this performance belongs to
    ///   - context: The Core Data context to create the performance in
    private func createHitPerformance(skill: Skill, athlete: Athlete?, stuntGroup: StuntGroup?, session: PracticeSession, context: NSManagedObjectContext) {
        let performance = SkillPerformance(context: context)
        performance.id = UUID()
        performance.status = PerformanceStatus.hit.rawValue
        performance.deductionValue = 0
        performance.session = session
        performance.skill = skill
        performance.skillNameSnapshot = skill.value(forKey: "name") as? String
        if let athlete {
            performance.athlete = athlete
            performance.athleteNameSnapshot = athlete.value(forKey: "name") as? String
        }
        if let stuntGroup {
            performance.stuntGroup = stuntGroup
        }
    }
    
    override func resetForm() {
        sessionDate = Date()
        focus = ""
        notes = ""
        showingAddSession = false
    }
}
