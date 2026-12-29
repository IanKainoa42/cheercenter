import CheerRulesKit
import CoreData
import XCTest

@testable import CheerCenter

@MainActor
final class RunThruServiceTests: XCTestCase {
    var testStack: SharedTestCoreDataStack!
    var sut: RunThruService!
    var team: Team!

    override func setUp() {
        super.setUp()
        testStack = SharedTestCoreDataStack.shared
        try? testStack.clearAllData()
        sut = RunThruService(context: testStack.managedObjectContext)
        team = testStack.createTestTeam(name: "Varsity", level: 3)
        try! testStack.managedObjectContext.save()
    }

    override func tearDown() {
        try? testStack.clearAllData()
        super.tearDown()
    }

    func test_GivenTeam_WhenCreatingRunThru_ThenRunThruExists() async throws {
        let runThru = try await sut.createRunThru(for: team)
        XCTAssertNotNil(runThru.id)
        XCTAssertEqual(runThru.team, team)
        XCTAssertEqual(runThru.mistakeCount, 0)
    }

    func test_GivenRunThru_WhenAddingMistake_ThenMistakeIsLinked() async throws {
        let runThru = try await sut.createRunThru(for: team)
        try await sut.addMistake(
            to: runThru,
            type: .buildingBobble,
            sectionName: "Stunts",
            skillName: "Liberty",
            groupName: "Group 1",
            athleteName: nil
        )
        XCTAssertEqual(runThru.mistakeCount, 1)
        let mistake = runThru.mistakesArray.first!
        XCTAssertEqual(mistake.mistakeType, PerformanceStatus.buildingBobble.rawValue)
        XCTAssertEqual(mistake.sectionName, "Stunts")
        XCTAssertEqual(mistake.groupName, "Group 1")
    }

    func test_GivenTeamWithRunThrus_WhenFetchingRecent_ThenOrderedByDate() async throws {
        let older = try await sut.createRunThru(for: team)
        older.date = Date().addingTimeInterval(-3600)
        let newer = try await sut.createRunThru(for: team)
        newer.date = Date()
        try testStack.managedObjectContext.save()

        let fetched = try await sut.fetchRunThrus(for: team, limit: 10)
        XCTAssertEqual(fetched.count, 2)
        XCTAssertEqual(fetched.first?.id, newer.id)
    }
}
