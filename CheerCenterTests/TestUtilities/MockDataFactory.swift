import CoreData
import XCTest
@testable import CheerCenter

/// A factory for creating mock Core Data objects for testing purposes.
/// This centralizes test data creation and ensures data integrity.
final class MockDataFactory {
    let context: NSManagedObjectContext

    init(context: NSManagedObjectContext) {
        self.context = context
    }

    /// Saves the managed object context.
    /// Call this after creating a set of related objects to persist them and obtain permanent IDs.
    func saveContext() {
        do {
            try context.save()
        } catch {
            XCTFail("MockDataFactory failed to save context: \(error)")
        }
    }

    func createTeam(name: String = "Test Team", level: Int16 = 1) -> Team {
        let team = Team(context: context)
        team.id = UUID()
        team.name = name
        team.level = level
        team.createdDate = Date()
        return team
    }

    func createAthlete(name: String, team: Team) -> Athlete {
        let athlete = Athlete(context: context)
        athlete.id = UUID()
        athlete.name = name
        athlete.team = team
        return athlete
    }

    func createRoutine(team: Team) -> Routine {
        let routine = Routine(context: context)
        routine.id = UUID()
        routine.createdDate = Date()
        routine.team = team
        return routine
    }

    func createSection(name: String, order: Int16, routine: Routine) -> Section {
        let section = Section(context: context)
        section.id = UUID()
        section.name = name
        section.order = order
        section.routine = routine
        return section
    }

    func createSkill(name: String, difficulty: String = "Level Appropriate", isSequence: Bool = false, sequenceSkills: [String]? = nil, section: Section? = nil, routine: Routine) -> Skill {
        let skill = Skill(context: context)
        skill.id = UUID()
        skill.name = name
        skill.difficulty = difficulty
        skill.isSequence = isSequence
        // Required Core Data fields (keep tests resilient to model changes)
        skill.isSpecialized = false
        skill.section = section
        skill.sectionName = section?.name ?? "Unassigned"
        skill.sectionOrder = section?.order ?? 0
        skill.routine = routine
        return skill
    }

    func createPracticeSession(date: Date, focus: String?, team: Team) -> PracticeSession {
        let session = PracticeSession(context: context)
        session.id = UUID()
        session.date = date
        session.focus = focus
        session.team = team
        return session
    }

    func createSkillPerformance(status: String, deductionValue: Double, session: PracticeSession, skill: Skill, athlete: Athlete) -> SkillPerformance {
        let performance = SkillPerformance(context: context)
        performance.id = UUID()
        performance.status = status
        performance.deductionValue = deductionValue
        performance.session = session
        performance.skill = skill
        performance.athlete = athlete
        return performance
    }

    /// Creates a fully populated team with athletes, a routine, sections, and skills.
    func createCompleteTeam(name: String, athleteCount: Int = 5, skillCount: Int = 6, sessionCount: Int = 0) -> Team {
        let team = createTeam(name: name)
        let routine = createRoutine(team: team)
        let section1 = createSection(name: "Stunts", order: 0, routine: routine)
        let section2 = createSection(name: "Tumbling", order: 1, routine: routine)

        for i in 0..<athleteCount { _ = createAthlete(name: "Athlete \(i + 1)", team: team) }
        for i in 0..<skillCount { let section = (i % 2 == 0) ? section1 : section2; _ = createSkill(name: "Skill \(i + 1)", section: section, routine: routine) }
        for _ in 0..<sessionCount { _ = createPracticeSession(date: Date(), focus: "General", team: team) }
        
        saveContext()
        return team
    }

    /// Generates practice sessions and performances to simulate real analytics data.
    @discardableResult
    func createPerformanceData(
        for team: Team,
        sessionCount: Int,
        performancesPerSession: Int
    ) -> [PracticeSession] {
        guard sessionCount > 0, performancesPerSession > 0 else { return [] }

        let athletes = (team.athletes?.allObjects as? [Athlete]) ?? []
        let skills = (team.routine?.skills?.allObjects as? [Skill]) ?? []
        guard !athletes.isEmpty, !skills.isEmpty else { return [] }

        var sessions: [PracticeSession] = []

        for index in 0..<sessionCount {
            let sessionDate = Calendar.current.date(byAdding: .day, value: -index, to: Date()) ?? Date()
            let focus = index.isMultiple(of: 2) ? "Stunts" : "Tumbling"
            let session = createPracticeSession(date: sessionDate, focus: focus, team: team)

            for performanceIndex in 0..<performancesPerSession {
                let athlete = athletes[performanceIndex % athletes.count]
                let skill = skills[performanceIndex % skills.count]
                let hit = (performanceIndex + index).isMultiple(of: 3) ? false : true
                let status = hit ? "Hit" : "Building Fall"
                let deduction = hit ? 0.0 : 0.25
                _ = createSkillPerformance(
                    status: status,
                    deductionValue: deduction,
                    session: session,
                    skill: skill,
                    athlete: athlete
                )
            }

            sessions.append(session)
        }

        saveContext()
        return sessions
    }
}
