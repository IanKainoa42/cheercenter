// swiftlint:disable force_try force_unwrapping force_cast
import XCTest
import CoreData
@testable import CheerCenter

@MainActor
final class StuntGroupComputedPropertiesTests: XCTestCase {
    private var testContext: NSManagedObjectContext!
    private var stuntGroup: StuntGroup!
    private var team: Team!

    override func setUp() {
        super.setUp()
        testContext = SharedTestCoreDataStack.shared.managedObjectContext
        try? SharedTestCoreDataStack.shared.clearAllData()

        // Create test data
        team = SharedTestCoreDataStack.shared.createTestTeam(name: "Test Team")
        stuntGroup = SharedTestCoreDataStack.shared.createTestStuntGroup(name: "Test Group", team: team)

        try! testContext.save()
    }

    override func tearDown() {
        try? SharedTestCoreDataStack.shared.clearAllData()
        testContext?.reset()
        testContext = nil
        stuntGroup = nil
        team = nil
        super.tearDown()
    }

    // MARK: - filledPositionsCount Tests

    func test_filledPositionsCount_withNoAthletes_returnsZero() {
        // Given: A stunt group with no athletes assigned
        // Then: The filled positions count should be 0
        XCTAssertEqual(stuntGroup.filledPositionsCount, 0)
    }

    func test_filledPositionsCount_withSomeAthletes_returnsCorrectCount() {
        // Given: A stunt group with a flyer and a spotter
        let athlete1 = SharedTestCoreDataStack.shared.createTestAthlete(name: "Flyer", team: team)
        let athlete2 = SharedTestCoreDataStack.shared.createTestAthlete(name: "Spotter", team: team)
        try! testContext.save()
        stuntGroup.flyer = athlete1
        stuntGroup.spotter = athlete2

        // Then: The filled positions count should be 2
        XCTAssertEqual(stuntGroup.filledPositionsCount, 2)
    }

    func test_filledPositionsCount_withAllAthletes_returnsFive() {
        // Given: A stunt group with all positions filled
        let athlete1 = SharedTestCoreDataStack.shared.createTestAthlete(name: "Flyer", team: team)
        let athlete2 = SharedTestCoreDataStack.shared.createTestAthlete(name: "Spotter", team: team)
        let athlete3 = SharedTestCoreDataStack.shared.createTestAthlete(name: "Base", team: team)
        try! testContext.save()
        stuntGroup.flyer = athlete1
        stuntGroup.spotter = athlete2
        stuntGroup.mainBase = athlete3
        stuntGroup.sideBase = SharedTestCoreDataStack.shared.createTestAthlete(name: "Side Base Athlete", team: team)
        stuntGroup.frontSpot = SharedTestCoreDataStack.shared.createTestAthlete(name: "Front Spot Athlete", team: team)

        // Then: The filled positions count should be 5
        XCTAssertEqual(stuntGroup.filledPositionsCount, 5)
    }

    // MARK: - athlete(for:) Tests

    func test_athleteForPositionKey_withValidKey_returnsCorrectAthlete() {
        // Given: An athlete is assigned to the flyer position
        let athlete1 = SharedTestCoreDataStack.shared.createTestAthlete(name: "Flyer", team: team)
        let athlete2 = SharedTestCoreDataStack.shared.createTestAthlete(name: "Spotter", team: team)
        try! testContext.save()
        stuntGroup.flyer = athlete1
        stuntGroup.spotter = athlete2

        // When: We request the athlete for the "flyer" key
        let foundAthlete = stuntGroup.athlete(for: "flyer")

        // Then: The correct athlete object should be returned
        XCTAssertNotNil(foundAthlete)
        XCTAssertEqual(foundAthlete?.objectID, athlete1.objectID)
    }

    func test_athleteForPositionKey_withInvalidKey_returnsNil() {
        // Given: A stunt group with some assignments
        let athlete1 = SharedTestCoreDataStack.shared.createTestAthlete(name: "Flyer", team: team)
        try! testContext.save()
        stuntGroup.flyer = athlete1

        // When: We request an athlete for a non-existent key
        let foundAthlete = stuntGroup.athlete(for: "invalid_key")

        // Then: The result should be nil
        XCTAssertNil(foundAthlete)
    }

    func test_athleteForPositionKey_withUnassignedPosition_returnsNil() {
        // Given: A stunt group where the side base is not assigned
        let athlete1 = SharedTestCoreDataStack.shared.createTestAthlete(name: "Flyer", team: team)
        try! testContext.save()
        stuntGroup.flyer = athlete1

        // When: We request the athlete for the "sideBase" key
        let foundAthlete = stuntGroup.athlete(for: "sideBase")

        // Then: The result should be nil
        XCTAssertNil(foundAthlete)
    }
}
