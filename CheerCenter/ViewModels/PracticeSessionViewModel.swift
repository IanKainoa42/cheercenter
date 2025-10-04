//
//  PracticeSessionViewModel.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation

@MainActor
final class PracticeSessionViewModel: BaseViewModelImpl {
    @Published var showingAddSession = false
    @Published var sessionDate = Date()
    @Published var focus = ""
    @Published var notes = ""
    @Published var lastCreatedSessionID: NSManagedObjectID?

    func prepareForNewSession(defaultFocus: String? = nil) {
        sessionDate = Date()
        focus = defaultFocus ?? ""
        notes = ""
        clearError()
        showingAddSession = true
    }

    func createSession(for team: Team, context: NSManagedObjectContext) async {
        await createSession(
            for: team,
            context: context,
            sessionDate: sessionDate,
            skillPerformances: []
        )
    }
    
    func createSession(
        for team: Team,
        context: NSManagedObjectContext,
        sessionDate: Date,
        skillPerformances: [SkillPerformanceData]
    ) async {
        await performCoreDataOperationAndSave(
            operation: { backgroundContext in
                guard let teamInContext = backgroundContext.object(with: team.objectID) as? Team else {
                    throw NSError(domain: "SessionCreation", code: 1, userInfo: [NSLocalizedDescriptionKey: "Unable to resolve team context"])
                }

                let session = PracticeSession(context: backgroundContext)
                session.id = UUID()
                session.date = sessionDate

                session.team = teamInContext
                session.routine = teamInContext.routine

                // Create skill performance records for every attempted skill
                for performanceData in skillPerformances {
                    let skillPerformance = SkillPerformance(context: backgroundContext)
                    skillPerformance.id = UUID()
                    skillPerformance.status = performanceData.status.rawValue
                    skillPerformance.deductionValue = max(performanceData.deduction, 0)
                    skillPerformance.notes = performanceData.notes
                    skillPerformance.skill = backgroundContext.object(with: performanceData.skill.objectID) as? Skill
                    if let athlete = performanceData.athlete {
                        skillPerformance.athlete = backgroundContext.object(with: athlete.objectID) as? Athlete
                    } else {
                        skillPerformance.athlete = nil
                    }
                    skillPerformance.skillNameSnapshot = performanceData.skill.name
                    skillPerformance.athleteNameSnapshot = performanceData.athlete?.name
                    skillPerformance.session = session
                }

                return session
            },
            onSuccess: { session in
                self.lastCreatedSessionID = session.objectID
                self.resetForm()
            }
        )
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
        
        var categoryPerformances: [String: [SkillPerformance]] = [:]
        for performance in performances {
            if let skill = performance.skill,
               let category = skill.category,
               let categoryName = category.value(forKey: "name") as? String {
                categoryPerformances[categoryName, default: []].append(performance)
            }
        }
        return categoryPerformances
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
    func getAllCategories() -> [NSManagedObject] { CategoryService.shared.getAllCategories() }
    
    func seedPerformances(for session: PracticeSession, context: NSManagedObjectContext) async {
        await performCoreDataOperationAndSave(
            operation: { backgroundContext in
                guard let sessionInContext = backgroundContext.object(with: session.objectID) as? PracticeSession else { return }
                guard let team = sessionInContext.team, let routine = sessionInContext.routine ?? team.routine, let rawSkills = routine.skills as? Set<Skill> else { return }

                let existingPerformances = sessionInContext.performances as? Set<SkillPerformance> ?? []

                var lookup = Set(existingPerformances.map { performance in
                    PerformanceKey(skillID: performance.skill?.objectID, athleteID: performance.athlete?.objectID, stuntGroupID: performance.stuntGroup?.objectID)
                })

                // Update snapshots for existing performances
                for performance in existingPerformances {
                    if let skillName = performance.skill?.name, performance.skillNameSnapshot != skillName {
                        performance.skillNameSnapshot = skillName
                    }
                    if let athleteName = performance.athlete?.name, performance.athleteNameSnapshot != athleteName {
                        performance.athleteNameSnapshot = athleteName
                    }
                }

                // For each skill in the routine, create hit performances for all assigned athletes
                for skill in rawSkills {
                    let isStuntOrTossSkill = OfficialSkillsData.shared.isStuntSkill(skill.name ?? "") || OfficialSkillsData.shared.isTossSkill(skill.name ?? "")
                    
                    if isStuntOrTossSkill {
                        if let stuntGroups = skill.stuntGroups as? Set<StuntGroup> {
                            for stuntGroup in stuntGroups {
                                let key = PerformanceKey(skillID: skill.objectID, athleteID: nil, stuntGroupID: stuntGroup.objectID)
                                if !lookup.contains(key) {
                                    self.createHitPerformance(skill: skill, athlete: nil, stuntGroup: stuntGroup, session: sessionInContext, context: backgroundContext)
                                    lookup.insert(key)
                                }
                            }
                        } else {
                            let key = PerformanceKey(skillID: skill.objectID, athleteID: nil, stuntGroupID: nil)
                            if !lookup.contains(key) {
                                self.createHitPerformance(skill: skill, athlete: nil, stuntGroup: nil, session: sessionInContext, context: backgroundContext)
                                lookup.insert(key)
                            }
                        }
                    } else {
                        let assignedAthletes = (skill.athletes as? Set<Athlete>) ?? []
                        
                        if assignedAthletes.isEmpty {
                            let key = PerformanceKey(skillID: skill.objectID, athleteID: nil, stuntGroupID: nil)
                            if !lookup.contains(key) {
                                self.createHitPerformance(skill: skill, athlete: nil, stuntGroup: nil, session: sessionInContext, context: backgroundContext)
                                lookup.insert(key)
                            }
                        } else {
                            for athlete in assignedAthletes {
                                let key = PerformanceKey(skillID: skill.objectID, athleteID: athlete.objectID, stuntGroupID: nil)
                                if !lookup.contains(key) {
                                    self.createHitPerformance(skill: skill, athlete: athlete, stuntGroup: nil, session: sessionInContext, context: backgroundContext)
                                    lookup.insert(key)
                                }
                            }
                        }
                    }
                }
            }
        )
    }

    private func createHitPerformance(skill: Skill, athlete: Athlete?, stuntGroup: StuntGroup?, session: PracticeSession, context: NSManagedObjectContext) {
        let performance = SkillPerformance(context: context)
        performance.id = UUID()
        performance.status = PerformanceStatus.hit.rawValue
        performance.deductionValue = 0
        performance.session = session
        performance.skill = skill
        performance.skillNameSnapshot = skill.name
        if let athlete {
            performance.athlete = athlete
            performance.athleteNameSnapshot = athlete.name
        }
        if let stuntGroup {
            performance.stuntGroup = stuntGroup
            // Snapshotting stunt group name might be useful here
        }
    }
    
    override func resetForm() {
        super.resetForm()
        sessionDate = Date()
        focus = ""
        notes = ""
        showingAddSession = false
    }
}

private struct PerformanceKey: Hashable {
    let skillID: NSManagedObjectID?
    let athleteID: NSManagedObjectID?
    let stuntGroupID: NSManagedObjectID?
}
