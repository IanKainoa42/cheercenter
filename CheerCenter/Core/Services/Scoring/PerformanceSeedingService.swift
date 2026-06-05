import CheerRulesKit
import CoreData

/// A service responsible for seeding default 'hit' performances for a practice session.
struct PerformanceSeedingService {
    /// Key for tracking unique skill performance combinations to avoid duplicates during seeding.
    private struct PerformanceKey: Hashable {
        let skill: Skill
        let athlete: Athlete?
        let stuntGroup: StuntGroup?

        static func == (lhs: PerformanceKey, rhs: PerformanceKey) -> Bool {
            lhs.skill == rhs.skill && lhs.athlete == rhs.athlete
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
            let routine = session.routine ?? team.routine
        else { return }

        // Prefetch skills with necessary relationships to avoid N+1 faults in the loop
        let skillRequest = Skill.fetchRequest()
        skillRequest.predicate = NSPredicate(format: "routine == %@", routine)
        skillRequest.relationshipKeyPathsForPrefetching = ["category", "stuntGroups", "athletes"]
        let routineSkills = (try? context.fetch(skillRequest)) ?? []

        // Prefetch existing performances to avoid N+1 faults when building the lookup
        let performanceRequest = SkillPerformance.fetchRequest()
        performanceRequest.predicate = NSPredicate(format: "session == %@", session)
        performanceRequest.relationshipKeyPathsForPrefetching = ["skill", "athlete", "stuntGroup"]
        let existingPerformances = (try? context.fetch(performanceRequest)) ?? []

        updatePerformanceSnapshots(existingPerformances)
        var lookup = buildExistingPerformanceLookup(existingPerformances)

        for skill in routineSkills {
            if isGroupSkill(skill) {
                seedStuntOrToss(skill: skill, session: session, lookup: &lookup, context: context)
            } else {
                seedIndividual(skill: skill, session: session, lookup: &lookup, context: context)
            }
        }
    }

    private static func updatePerformanceSnapshots(_ performances: some Sequence<SkillPerformance>) {
        for performance in performances {
            if let skillName = performance.skill?.name,
                performance.skillNameSnapshot != skillName {
                performance.skillNameSnapshot = skillName
            }
            if let athleteName = performance.athlete?.name,
                performance.athleteNameSnapshot != athleteName {
                performance.athleteNameSnapshot = athleteName
            }
        }
    }

    /// Builds a lookup set of existing performance keys to avoid duplicates.
    private static func buildExistingPerformanceLookup(_ performances: some Sequence<SkillPerformance>)
        -> Set<PerformanceKey> {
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

    /// Determines whether a skill should be treated as a "group" skill (stunts/tosses/pyramids)
    /// versus an individual skill (tumbling/jumps) for performance seeding.
    ///
    /// Important: Official basket toss skill names rarely contain the word "toss" (e.g., "Ball kick"),
    /// so we must not rely on name heuristics here. Prefer Core Data category/section metadata first.
    private static func isGroupSkill(_ skill: Skill) -> Bool {
        if let derived = skill.derivedCategoryType {
            // Map local RoutineDifficultyCategoryType to CheerRulesKit's SkillCategory
            let isGroup: Bool
            switch derived {
            case .stunts, .tosses, .pyramid:
                isGroup = true
            case .standingTumbling, .runningTumbling, .jumps:
                isGroup = false
            }
            return isGroup
        }

        let categoryName = skill.category?.name ?? ""
        if SkillCategoryConstants.isStuntCategory(categoryName)
            || SkillCategoryConstants.isTossCategory(categoryName)
            || categoryName.localizedCaseInsensitiveContains("Pyramid") {
            return true
        }

        let sectionName = skill.sectionName ?? ""
        if sectionName.localizedCaseInsensitiveContains("Stunt")
            || sectionName.localizedCaseInsensitiveContains("Toss")
            || sectionName.localizedCaseInsensitiveContains("Basket")
            || sectionName.localizedCaseInsensitiveContains("Pyramid") {
            return true
        }

        // Last-resort heuristic for manually entered skills without category metadata.
        let name = skill.name ?? ""
        return name.localizedCaseInsensitiveContains("stunt")
            || name.localizedCaseInsensitiveContains("pyramid")
            || name.localizedCaseInsensitiveContains("basket")
            || name.localizedCaseInsensitiveContains("rewind")
            || name.localizedCaseInsensitiveContains("ball up")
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
