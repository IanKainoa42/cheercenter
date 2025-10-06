import Foundation
import CoreData
import XCTest
@testable import CheerCenter

// MARK: - Mock Data Factory
class MockDataFactory {
    private let context: NSManagedObjectContext
    
    init(context: NSManagedObjectContext) {
        self.context = context
    }
    
    // MARK: - Team Creation
    
    func createTeam(
        name: String = "Test Team",
        level: Int16 = 2,
        division: String? = "Senior",
        ageCategory: String? = "Senior",
        tier: String? = "Elite",
        ageDivision: String? = "Senior",
        sizeClass: String? = "Large"
    ) -> Team {
        let team = Team(context: context)
        team.id = UUID()
        team.name = name
        team.level = level
        team.division = division
        team.ageCategory = ageCategory
        team.tier = tier
        team.ageDivision = ageDivision
        team.sizeClass = sizeClass
        team.createdDate = Date()
        return team
    }
    
    // MARK: - Athlete Creation
    
    func createAthlete(
        name: String = "Test Athlete",
        team: Team? = nil
    ) -> Athlete {
        let athlete = Athlete(context: context)
        athlete.id = UUID()
        athlete.name = name
        
        if let team = team {
            athlete.team = team
        }
        
        return athlete
    }
    
    func createAthletes(count: Int, team: Team? = nil) -> [Athlete] {
        return (1...count).map { index in
            createAthlete(name: "Athlete \(index)", team: team)
        }
    }
    
    // MARK: - Routine Creation
    
    func createRoutine(team: Team? = nil) -> Routine {
        let routine = Routine(context: context)
        routine.id = UUID()
        routine.createdDate = Date()
        
        if let team = team {
            routine.team = team
        }
        
        return routine
    }
    
    // MARK: - Section Creation
    
    func createSection(
        name: String = "Test Section",
        order: Int16 = 0,
        routine: Routine? = nil
    ) -> Section {
        let section = Section(context: context)
        section.id = UUID()
        section.name = name
        section.order = order
        
        if let routine = routine {
            section.routine = routine
        }
        
        return section
    }
    
    // MARK: - Skill Creation
    
    func createSkill(
        name: String = "Test Skill",
        difficulty: String = "Level Appropriate",
        isSequence: Bool = false,
        sequenceSkills: String? = nil,
        sectionName: String? = "Stunts",
        sectionOrder: Int16 = 0,
        sectionType: String? = "Stunts",
        isSpecialized: Bool = false,
        attemptCount: Int16 = 1,
        section: Section? = nil,
        routine: Routine? = nil
    ) -> Skill {
        let skill = Skill(context: context)
        skill.id = UUID()
        skill.name = name
        skill.difficulty = difficulty
        skill.isSequence = isSequence
        skill.sequenceSkills = sequenceSkills
        skill.sectionName = sectionName
        skill.sectionOrder = sectionOrder
        skill.sectionType = sectionType
        skill.isSpecialized = isSpecialized
        skill.attemptCount = attemptCount
        
        if let section = section {
            skill.section = section
        }
        
        if let routine = routine {
            skill.routine = routine
        }
        
        return skill
    }
    
    func createSkills(count: Int, routine: Routine? = nil) -> [Skill] {
        return (1...count).map { index in
            createSkill(name: "Skill \(index)", routine: routine)
        }
    }
    
    // MARK: - Practice Session Creation
    
    func createPracticeSession(
        date: Date = Date(),
        focus: String? = "Stunts",
        notes: String? = "Great practice session",
        team: Team? = nil,
        routine: Routine? = nil
    ) -> PracticeSession {
        let session = PracticeSession(context: context)
        session.id = UUID()
        session.date = date
        session.focus = focus
        session.notes = notes
        
        if let team = team {
            session.team = team
        }
        
        if let routine = routine {
            session.routine = routine
        }
        
        return session
    }
    
    // MARK: - Skill Performance Creation
    
    func createSkillPerformance(
        status: String = "Hit",
        deductionValue: Double = 0.0,
        notes: String? = nil,
        skillNameSnapshot: String? = nil,
        athleteNameSnapshot: String? = nil,
        session: PracticeSession? = nil,
        skill: Skill? = nil,
        athlete: Athlete? = nil
    ) -> SkillPerformance {
        let performance = SkillPerformance(context: context)
        performance.id = UUID()
        performance.status = status
        performance.deductionValue = deductionValue
        performance.notes = notes
        performance.skillNameSnapshot = skillNameSnapshot
        performance.athleteNameSnapshot = athleteNameSnapshot
        
        if let session = session {
            performance.session = session
        }
        
        if let skill = skill {
            performance.skill = skill
        }
        
        if let athlete = athlete {
            performance.athlete = athlete
        }
        
        return performance
    }
    
    // MARK: - Stunt Group Creation
    
    func createStuntGroup(
        name: String = "Test Stunt Group",
        team: Team? = nil,
        flyer: Athlete? = nil,
        spotter: Athlete? = nil,
        mainBase: Athlete? = nil,
        sideBase: Athlete? = nil,
        frontSpot: Athlete? = nil
    ) -> StuntGroup {
        let stuntGroup = StuntGroup(context: context)
        stuntGroup.id = UUID()
        stuntGroup.name = name
        stuntGroup.createdDate = Date()
        
        if let team = team {
            stuntGroup.team = team
        }
        
        if let flyer = flyer {
            stuntGroup.flyer = flyer
        }
        
        if let spotter = spotter {
            stuntGroup.spotter = spotter
        }
        
        if let mainBase = mainBase {
            stuntGroup.mainBase = mainBase
        }
        
        if let sideBase = sideBase {
            stuntGroup.sideBase = sideBase
        }
        
        if let frontSpot = frontSpot {
            stuntGroup.frontSpot = frontSpot
        }
        
        return stuntGroup
    }
    
    // MARK: - Category Creation
    
    func createCategory(
        name: String = "Test Category",
        displayOrder: Int16 = 0,
        isMainCategory: Bool = true
    ) -> CheerCenter.Category {
        let category = Category(context: context)
        category.id = UUID()
        category.name = name
        category.displayOrder = displayOrder
        category.isMainCategory = isMainCategory
        return category
    }
    
    // MARK: - Complete Team Setup
    
    func createCompleteTeam(
        name: String = "Complete Test Team",
        athleteCount: Int = 5,
        skillCount: Int = 10,
        sessionCount: Int = 3
    ) -> Team {
        let team = createTeam(name: name)
        
        // Create athletes
        let athletes = createAthletes(count: athleteCount, team: team)
        
        // Create routine
        let routine = createRoutine(team: team)
        
        // Create sections
        let stuntSection = createSection(name: "Stunts", order: 0, routine: routine)
        let tumblingSection = createSection(name: "Tumbling", order: 1, routine: routine)
        
        // Create skills
        let stuntSkills = createSkills(count: skillCount / 2, routine: routine)
        let tumblingSkills = createSkills(count: skillCount / 2, routine: routine)
        
        // Assign skills to sections
        for skill in stuntSkills {
            skill.section = stuntSection
            skill.sectionName = "Stunts"
        }
        
        for skill in tumblingSkills {
            skill.section = tumblingSection
            skill.sectionName = "Tumbling"
        }
        
        // Create practice sessions
        for i in 1...sessionCount {
            let sessionDate = Calendar.current.date(byAdding: .day, value: -i, to: Date()) ?? Date()
            let session = createPracticeSession(date: sessionDate, team: team, routine: routine)
            
            // Create some performances
            for athlete in athletes.prefix(3) {
                for skill in stuntSkills.prefix(2) {
                    _ = createSkillPerformance(
                        status: Bool.random() ? "Hit" : "Athlete Fall",
                        deductionValue: Double.random(in: 0...0.5),
                        session: session,
                        skill: skill,
                        athlete: athlete
                    )
                }
            }
        }
        
        return team
    }
    
    // MARK: - Performance Data Creation
    
    func createPerformanceData(
        for team: Team,
        sessionCount: Int = 5,
        performancesPerSession: Int = 10
    ) -> [PracticeSession] {
        var sessions: [PracticeSession] = []
        
        for i in 1...sessionCount {
            let sessionDate = Calendar.current.date(byAdding: .day, value: -i, to: Date()) ?? Date()
            let session = createPracticeSession(date: sessionDate, team: team)
            
            // Create performances
            for _ in 1...performancesPerSession {
                let statuses = ["Hit", "Athlete Fall", "Building Bobble", "Building Fall"]
                let status = statuses.randomElement() ?? "Hit"
                let deduction = status == "Hit" ? 0.0 : Double.random(in: 0.1...1.0)
                
                _ = createSkillPerformance(
                    status: status,
                    deductionValue: deduction,
                    session: session
                )
            }
            
            sessions.append(session)
        }
        
        return sessions
    }
}

// MARK: - Test Data Cleanup
extension MockDataFactory {
    func cleanupAllData() {
        let entityNames = [
            "Team", "Athlete", "Routine", "Section", "Skill",
            "PracticeSession", "SkillPerformance", "StuntGroup", "Category"
        ]
        
        for entityName in entityNames {
            let request = NSFetchRequest<NSFetchRequestResult>(entityName: entityName)
            let deleteRequest = NSBatchDeleteRequest(fetchRequest: request)
            
            do {
                try context.execute(deleteRequest)
            } catch {
                print("Failed to delete \(entityName): \(error)")
            }
        }
        
        try? context.save()
    }
}

// MARK: - Test Assertions
class TestAssertions {
    static func assertTeamValid(_ team: Team) {
        XCTAssertNotNil(team.id)
        XCTAssertNotNil(team.name)
        XCTAssertFalse(team.name?.isEmpty ?? true)
        XCTAssertNotNil(team.createdDate)
    }
    
    static func assertAthleteValid(_ athlete: Athlete) {
        XCTAssertNotNil(athlete.id)
        XCTAssertNotNil(athlete.name)
        XCTAssertFalse(athlete.name?.isEmpty ?? true)
    }
    
    static func assertSkillValid(_ skill: Skill) {
        XCTAssertNotNil(skill.id)
        XCTAssertNotNil(skill.name)
        XCTAssertFalse(skill.name?.isEmpty ?? true)
        XCTAssertNotNil(skill.difficulty)
    }
    
    static func assertPracticeSessionValid(_ session: PracticeSession) {
        XCTAssertNotNil(session.id)
        XCTAssertNotNil(session.date)
    }
    
    static func assertSkillPerformanceValid(_ performance: SkillPerformance) {
        XCTAssertNotNil(performance.id)
        XCTAssertNotNil(performance.status)
        XCTAssertTrue(performance.deductionValue >= 0)
    }
}
