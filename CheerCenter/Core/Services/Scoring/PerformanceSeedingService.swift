import CoreData

/// A service responsible for seeding default 'hit' performances for a practice session.
struct PerformanceSeedingService {

    /// Key for tracking unique skill performance combinations to avoid duplicates during seeding.
    private struct PerformanceKey: Hashable {
        let skill: Skill
        let athlete: Athlete?
        let stuntGroup: StuntGroup?

        static func == (lhs: PerformanceKey, rhs: PerformanceKey) -> Bool {
            return lhs.skill == rhs.skill && lhs.athlete == rhs.athlete
                && lhs.stuntGroup == rhs.stuntGroup
        }

        func hash(into hasher: inout Hasher) {
            hasher.combine(skill)
            hasher.combine(athlete)
            hasher.combine(stuntGroup)
        }
    }

    /// Seeds performance records for all skills in a session's routine.
    /// Handles both individual skills and stunt/toss skills with different assignment patterns.
    /// - Parameters:
    ///   - session: The practice session to seed performances for.
    ///   - context: The Core Data context to perform operations in.
    static func seedPerformances(for session: PracticeSession, in context: NSManagedObjectContext) {
        guard let team = session.team,
            let routine = session.routine ?? team.routine,
            let routineSkills = routine.skills as? Set<Skill>
        else { return }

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
            if let skillName = performance.skill?.name,
                performance.skillNameSnapshot != skillName
            {
                performance.skillNameSnapshot = skillName
            }
            if let athleteName = performance.athlete?.name,
                performance.athleteNameSnapshot != athleteName
            {
                performance.athleteNameSnapshot = athleteName
            }
        }
    }

    /// Builds a lookup set of existing performance keys to avoid duplicates.
    private static func buildExistingPerformanceLookup(_ performances: Set<SkillPerformance>)
        -> Set<PerformanceKey>
    {
        Set(
            performances.compactMap { performance in
                guard let skill = performance.skill else { return nil }
                return PerformanceKey(
                    skill: skill,
                    athlete: performance.athlete,
                    stuntGroup: performance.stuntGroup
                )
            })
    }

    /// Determines if a skill is a stunt or toss skill based on its name.
    private static func isStuntOrToss(_ skill: Skill) -> Bool {
        let skillName = skill.name ?? ""
        return OfficialSkillsData.shared.isStuntSkill(skillName)
            || OfficialSkillsData.shared.isTossSkill(skillName)
    }

    private static func seedStuntOrToss(
        skill: Skill,
        session: PracticeSession,
        lookup: inout Set<PerformanceKey>,
        context: NSManagedObjectContext
    ) {
        if let stuntGroups = skill.stuntGroups as? Set<StuntGroup>, !stuntGroups.isEmpty {
            for stuntGroup in stuntGroups {
                let key = PerformanceKey(
                    skill: skill, athlete: nil, stuntGroup: stuntGroup)
                if !lookup.contains(key) {
                    createHitPerformance(
                        skill: skill, athlete: nil, stuntGroup: stuntGroup, session: session,
                        context: context)
                    lookup.insert(key)
                }
            }
        } else {
            let key = PerformanceKey(skill: skill, athlete: nil, stuntGroup: nil)
            if !lookup.contains(key) {
                createHitPerformance(
                    skill: skill, athlete: nil, stuntGroup: nil, session: session, context: context)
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
            let key = PerformanceKey(skill: skill, athlete: nil, stuntGroup: nil)
            if !lookup.contains(key) {
                createHitPerformance(
                    skill: skill, athlete: nil, stuntGroup: nil, session: session, context: context)
                lookup.insert(key)
            }
        } else {
            for athlete in assignedAthletes {
                let key = PerformanceKey(
                    skill: skill, athlete: athlete, stuntGroup: nil)
                if !lookup.contains(key) {
                    createHitPerformance(
                        skill: skill, athlete: athlete, stuntGroup: nil, session: session,
                        context: context)
                    lookup.insert(key)
                }
            }
        }
    }

    /// Creates a hit performance record for seeding purposes.
    private static func createHitPerformance(
        skill: Skill, athlete: Athlete?, stuntGroup: StuntGroup?, session: PracticeSession,
        context: NSManagedObjectContext
    ) {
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
        }
    }
}
