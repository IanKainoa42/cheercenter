import CoreData

/// A service responsible for seeding default 'hit' performances for a practice session.
struct PerformanceSeedingService {

    /// Key for tracking unique skill performance combinations to avoid duplicates during seeding.
    private struct PerformanceKey: Hashable {
        let skillID: NSManagedObjectID?
        let athleteID: NSManagedObjectID?
        let stuntGroupID: NSManagedObjectID?
    }

    /// Seeds performance records for all skills in a session's routine.
    /// Handles both individual skills and stunt/toss skills with different assignment patterns.
    /// - Parameters:
    ///   - session: The practice session to seed performances for.
    ///   - context: The Core Data context to perform operations in.
    static func seedPerformances(for session: PracticeSession, in context: NSManagedObjectContext) {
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

    private static func updatePerformanceSnapshots(_ performances: Set<SkillPerformance>) {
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

    /// Builds a lookup set of existing performance keys to avoid duplicates.
    private static func buildExistingPerformanceLookup(_ performances: Set<SkillPerformance>) -> Set<PerformanceKey> {
        Set(performances.compactMap { performance in
            guard let skillID = performance.skill?.objectID else { return nil }
            return PerformanceKey(
                skillID: skillID,
                athleteID: performance.athlete?.objectID,
                stuntGroupID: performance.stuntGroup?.objectID
            )
        })
    }

    /// Determines if a skill is a stunt or toss skill based on its name.
    private static func isStuntOrToss(_ skill: Skill) -> Bool {
        let skillName = skill.value(forKey: "name") as? String ?? ""
        return OfficialSkillsData.shared.isStuntSkill(skillName) || OfficialSkillsData.shared.isTossSkill(skillName)
    }

    private static func seedStuntOrToss(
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

    private static func seedIndividual(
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

    /// Creates a hit performance record for seeding purposes.
    private static func createHitPerformance(skill: Skill, athlete: Athlete?, stuntGroup: StuntGroup?, session: PracticeSession, context: NSManagedObjectContext) {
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
}