import CoreData
import XCTest

@testable import CheerCenter

@MainActor
class TeamDashboardViewModelTests: XCTestCase {
    var context: NSManagedObjectContext!
    var team: Team!
    var viewModel: TeamDashboardViewModel!

    override func setUp() {
        super.setUp()
        // Setup in-memory Core Data
        let container = NSPersistentContainer(name: "CheerCenter")
        let description = NSPersistentStoreDescription()
        description.type = NSInMemoryStoreType
        container.persistentStoreDescriptions = [description]
        container.loadPersistentStores { _, error in
            if let error = error {
                fatalError("Failed to load store: \(error)")
            }
        }
        context = container.viewContext

        // Create basic team
        team = Team(context: context)
        team.id = UUID()
        team.name = "Test Team"
    }

    override func tearDown() {
        viewModel = nil
        team = nil
        context = nil
        super.tearDown()
    }

    func testInitialState() {
        viewModel = TeamDashboardViewModel(team: team, context: context)
        XCTAssertEqual(viewModel.currentHitStreak, 0)
        XCTAssertEqual(viewModel.runThroughsLast7Days, 0)
        XCTAssertNil(viewModel.upcomingCompetition)
    }

    func testHitStreakCalculation() {
        // Create sessions
        let session1 = PracticeSession(context: context)
        session1.date = Date().addingTimeInterval(-86_400 * 3)  // 3 days ago
        session1.id = UUID()

        // Session 1: Hit (0 deductions)
        let note1 = SkillPerformance(context: context)
        note1.deductionValue = 0.0
        note1.session = session1

        // Add to team
        team.addToPracticeSessions(session1)

        viewModel = TeamDashboardViewModel(team: team, context: context)
        viewModel.refreshData()

        XCTAssertEqual(viewModel.currentHitStreak, 1, "Should have 1 hit streak")

        // Session 2: Miss (deduction)
        let session2 = PracticeSession(context: context)
        session2.date = Date().addingTimeInterval(-86_400 * 2)  // 2 days ago
        session2.id = UUID()

        let note2 = SkillPerformance(context: context)
        note2.deductionValue = 0.5
        note2.session = session2
        team.addToPracticeSessions(session2)

        viewModel.refreshData()
        XCTAssertEqual(viewModel.currentHitStreak, 0, "Streak should reset after miss")

        // Session 3: Hit
        let session3 = PracticeSession(context: context)
        session3.date = Date().addingTimeInterval(-86_400 * 1)  // 1 day ago
        session3.id = UUID()
        let note3 = SkillPerformance(context: context)
        note3.deductionValue = 0.0
        note3.session = session3
        team.addToPracticeSessions(session3)

        viewModel.refreshData()
        XCTAssertEqual(viewModel.currentHitStreak, 1, "Streak should be 1 again")

        // Session 4: Hit
        let session4 = PracticeSession(context: context)
        session4.date = Date()  // Today
        session4.id = UUID()
        let note4 = SkillPerformance(context: context)
        note4.deductionValue = 0.0
        note4.session = session4
        team.addToPracticeSessions(session4)

        viewModel.refreshData()
        XCTAssertEqual(viewModel.currentHitStreak, 2, "Streak should be 2")
    }

    func testRunThroughsLast7Days() {
        // Session 8 days ago (should not count)
        let s1 = PracticeSession(context: context)
        s1.date = Calendar.current.date(byAdding: .day, value: -8, to: Date())
        s1.id = UUID()

        // Session 3 days ago (should count)
        let s2 = PracticeSession(context: context)
        s2.date = Calendar.current.date(byAdding: .day, value: -3, to: Date())
        s2.id = UUID()

        team.addToPracticeSessions(s1)
        team.addToPracticeSessions(s2)

        viewModel = TeamDashboardViewModel(team: team, context: context)
        viewModel.refreshData()
    }

    func testTeamHitProbability() {
        // Create Routine and Skills
        let routine = Routine(context: context)
        routine.id = UUID()
        team.routine = routine

        let s1 = Skill(context: context)
        s1.id = UUID()
        let s2 = Skill(context: context)
        s2.id = UUID()
        routine.addToSkills(s1)
        routine.addToSkills(s2)

        // Skill 1: 100% Hit Rate (Hit / Attempt)
        let p1 = SkillPerformance(context: context)
        p1.deductionValue = 0.0
        p1.skill = s1
        // Need to ensure performance counts as attempt?
        // Logic uses skill.performances.count
        s1.addToPerformances(p1)

        // Skill 2: 50% Hit Rate
        let performance2Hit = SkillPerformance(context: context)
        performance2Hit.deductionValue = 0.0
        performance2Hit.skill = s2
        s2.addToPerformances(performance2Hit)

        let performance2Miss = SkillPerformance(context: context)
        performance2Miss.deductionValue = 1.0
        performance2Miss.skill = s2
        s2.addToPerformances(performance2Miss)

        viewModel = TeamDashboardViewModel(team: team, context: context)
        viewModel.refreshData()

        // Expected: 1.0 * 0.5 = 0.5
        XCTAssertEqual(viewModel.teamHitProbability, 0.5, accuracy: 0.01)
    }
    func testProblematicSkills() {
        // Create Routine and Skills
        let routine = Routine(context: context)
        routine.id = UUID()
        team.routine = routine

        // Skill 1: 3 attempts, 0 hits (0% hit rate) -> Should NOT show (attempts < 5)
        let s1 = Skill(context: context)
        s1.id = UUID()
        s1.name = "Low Attempts"
        routine.addToSkills(s1)
        for _ in 0..<3 {
            let p = SkillPerformance(context: context)
            p.deductionValue = 1.0
            p.skill = s1
            s1.addToPerformances(p)
        }

        // Skill 2: 10 attempts, 9 hits (90% hit rate) -> Should Show (< 95%)
        let s2 = Skill(context: context)
        s2.id = UUID()
        s2.name = "Problem Skill"
        routine.addToSkills(s2)
        for _ in 0..<9 {
            let p = SkillPerformance(context: context)
            p.deductionValue = 0.0
            p.skill = s2
            s2.addToPerformances(p)
        }
        let performanceMiss = SkillPerformance(context: context)
        performanceMiss.deductionValue = 1.0
        performanceMiss.skill = s2
        s2.addToPerformances(performanceMiss)

        // Skill 3: 10 attempts, 10 hits (100% hit rate) -> Should NOT Show
        let s3 = Skill(context: context)
        s3.id = UUID()
        s3.name = "Good Skill"
        routine.addToSkills(s3)
        for _ in 0..<10 {
            let p = SkillPerformance(context: context)
            p.deductionValue = 0.0
            p.skill = s3
            s3.addToPerformances(p)
        }

        viewModel = TeamDashboardViewModel(team: team, context: context)
        viewModel.refreshData()

        XCTAssertEqual(viewModel.problematicSkills.count, 1)
        XCTAssertEqual(viewModel.problematicSkills.first?.name, "Problem Skill")
        XCTAssertEqual(viewModel.problematicSkills.first?.hitRate ?? 0.0, 0.9, accuracy: 0.01)
    }

    func testCategoryStats() {
        // Create Routine and Skills
        let routine = Routine(context: context)
        routine.id = UUID()
        team.routine = routine

        // Stunt Skill: 2 attempts, 1 hit
        let s1 = Skill(context: context)
        s1.id = UUID()
        s1.sectionName = "Stunts"
        routine.addToSkills(s1)
        let performance1Hit = SkillPerformance(context: context)
        performance1Hit.deductionValue = 0.0
        performance1Hit.skill = s1
        let performance1Miss = SkillPerformance(context: context)
        performance1Miss.deductionValue = 1.0
        performance1Miss.skill = s1
        s1.addToPerformances(NSSet(array: [performance1Hit, performance1Miss]))

        // Tumbling Skill: 2 attempts, 2 hits
        let s2 = Skill(context: context)
        s2.id = UUID()
        s2.sectionName = "Tumbling"
        routine.addToSkills(s2)
        let performance2Hit1 = SkillPerformance(context: context)
        performance2Hit1.deductionValue = 0.0
        performance2Hit1.skill = s2
        let performance2Hit2 = SkillPerformance(context: context)
        performance2Hit2.deductionValue = 0.0
        performance2Hit2.skill = s2
        s2.addToPerformances(NSSet(array: [performance2Hit1, performance2Hit2]))

        viewModel = TeamDashboardViewModel(team: team, context: context)
        viewModel.refreshData()

        XCTAssertEqual(viewModel.categoryStats.count, 2)

        let stunts = viewModel.categoryStats.first { $0.category == "Stunts" }
        XCTAssertNotNil(stunts)
        XCTAssertEqual(stunts?.hitRate ?? 0.0, 0.5, accuracy: 0.01)

        let tumbling = viewModel.categoryStats.first { $0.category == "Tumbling" }
        XCTAssertNotNil(tumbling)
        XCTAssertEqual(tumbling?.hitRate ?? 0.0, 1.0, accuracy: 0.01)
    }

    func testAdvancedTeamStats() {
        // Create Routine and Skills
        let routine = Routine(context: context)
        routine.id = UUID()
        team.routine = routine

        let skill = Skill(context: context)
        skill.id = UUID()
        routine.addToSkills(skill)

        // Session 1: 1 Hit, 1 Miss (0.5 deduction)
        let s1 = PracticeSession(context: context)
        s1.id = UUID()
        s1.date = Date()
        let p1 = SkillPerformance(context: context)
        p1.deductionValue = 0.0
        p1.skill = skill
        p1.session = s1
        let p2 = SkillPerformance(context: context)
        p2.deductionValue = 0.5
        p2.skill = skill
        p2.session = s1
        s1.addToPerformances(NSSet(array: [p1, p2]))

        // Session 2: 1 Hit
        let s2 = PracticeSession(context: context)
        s2.id = UUID()
        s2.date = Date()
        let p3 = SkillPerformance(context: context)
        p3.deductionValue = 0.0
        p3.skill = skill
        p3.session = s2
        s2.addToPerformances(NSSet(array: [p3]))

        team.addToPracticeSessions(NSSet(array: [s1, s2]))

        viewModel = TeamDashboardViewModel(team: team, context: context)
        viewModel.refreshData()

        // Total Attempts: 3
        // Total Hits: 2
        // Hit %: 2/3 = 66.6%
        // Total Deductions: 0.5

        XCTAssertEqual(viewModel.skillsThrown, 3)
        XCTAssertEqual(viewModel.skillsHit, 2)
        XCTAssertEqual(viewModel.hitPercentage, 0.666, accuracy: 0.01)
        XCTAssertEqual(viewModel.totalDeductions, 0.5, accuracy: 0.01)
    }
}
