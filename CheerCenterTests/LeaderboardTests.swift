import CoreData
import XCTest

@testable import CheerCenter

@MainActor
class LeaderboardTests: XCTestCase {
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

    func testLeaderboardCalculations() {
        // Create Athletes
        let a1 = Athlete(context: context)
        a1.id = UUID()
        a1.name = "Athlete 1 (High Accuracy)"
        team.addToAthletes(a1)

        let a2 = Athlete(context: context)
        a2.id = UUID()
        a2.name = "Athlete 2 (Low Accuracy)"
        team.addToAthletes(a2)

        // Create Practice Session
        let session = PracticeSession(context: context)
        session.date = Date()
        session.id = UUID()
        team.addToPracticeSessions(session)

        // Athlete 1: 5 Hits, 0 Misses (100%)
        for _ in 0..<5 {
            let p = SkillPerformance(context: context)
            p.status = "Hit"  // Assuming "Hit" string or similar logic
            p.deductionValue = 0.0
            p.athlete = a1
            p.session = session
            p.skill = Skill(context: context)  // Dummy skill
        }

        // Athlete 2: 3 Hits, 2 Misses (60%), 5 Total Attempts
        for _ in 0..<3 {
            let p = SkillPerformance(context: context)
            p.status = "Hit"
            p.deductionValue = 0.0
            p.athlete = a2
            p.session = session
            p.skill = Skill(context: context)
        }
        for _ in 0..<2 {
            let p = SkillPerformance(context: context)
            p.status = "Athlete Fall"
            p.deductionValue = 1.0
            p.athlete = a2
            p.session = session
            p.skill = Skill(context: context)
        }

        viewModel = TeamDashboardViewModel(team: team, context: context)
        viewModel.refreshData()

        // precise assertions depend on sort order stability if equal, but here rates are distinct

        // Top Hit Rate check
        // Athlete 1: 100%, Athlete 2: 60%
        XCTAssertEqual(viewModel.topHitRateAthletes.count, 2)
        XCTAssertEqual(viewModel.topHitRateAthletes.first?.name, a1.name)
        XCTAssertEqual(viewModel.topHitRateAthletes.first?.value, "100.0%")

        // Weakest Areas check
        // Should only show Athlete 2 (60%) if we filter for < 100%?
        // Logic: .filter { $0.2 >= 5 && $0.1 < 1.0 }
        // Athlete 1 is 100%, so excluded. Athlete 2 is 60%, included.
        XCTAssertEqual(viewModel.lowestHitRateAthletes.count, 1)
        XCTAssertEqual(viewModel.lowestHitRateAthletes.first?.name, a2.name)
        XCTAssertEqual(viewModel.lowestHitRateAthletes.first?.value, "60.0%")

        // Hardest Worker check (Skill Count)
        // Both have 5 performances/skills created above attached to them via the performance loop?
        // Wait, 'Hardest Worker' logic uses `athlete.skills?.count`.
        // I created dummy skills but didn't assign them to `athlete.skills` explicitly, only to `performance.skill`.
        // Let's explicitly assign skills to athlete.

        let s1 = Skill(context: context)
        s1.id = UUID()
        let s2 = Skill(context: context)
        s2.id = UUID()
        a1.addToSkills(s1)
        a1.addToSkills(s2)  // A1 has 2 skills

        let s3 = Skill(context: context)
        s3.id = UUID()
        a2.addToSkills(s3)  // A2 has 1 skill

        viewModel.refreshData()

        XCTAssertEqual(viewModel.hardestWorkerAthletes.first?.name, a1.name)
        XCTAssertEqual(viewModel.hardestWorkerAthletes.first?.value, "2")
    }
}
