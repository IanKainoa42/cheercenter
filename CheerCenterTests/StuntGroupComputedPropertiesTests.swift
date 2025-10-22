import XCTest
import CoreData
@testable import CheerCenter

@MainActor
final class StuntGroupComputedPropertiesTests: XCTestCase {

    private var testContext: NSManagedObjectContext!
    private var stuntGroup: StuntGroup!
    private var athlete1: Athlete!
    private var athlete2: Athlete!
    private var athlete3: Athlete!

    override func setUp() {
        super.setUp()
        testContext = SharedTestCoreDataStack.shared.managedObjectContext

        // Create test data
        let team = Team(context: testContext)
        team.name = "Test Team"

        athlete1 = Athlete(context: testContext)
        athlete1.name = "Flyer Athlete"
        athlete1.team = team

        athlete2 = Athlete(context: testContext)
        athlete2.name = "Spotter Athlete"
        athlete2.team = team

        athlete3 = Athlete(context: testContext)
        athlete3.name = "Base Athlete"
        athlete3.team = team

        stuntGroup = StuntGroup(context: testContext)
        stuntGroup.name = "Test Group"
        stuntGroup.team = team

        try? testContext.save() // Use try? or do-catch in tests to avoid force-try
    }

    override func tearDown() {
        try? SharedTestCoreDataStack.shared.clearAllData()
        testContext = nil
        stuntGroup = nil
        athlete1 = nil
        athlete2 = nil
        athlete3 = nil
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
        stuntGroup.flyer = athlete1
        stuntGroup.spotter = athlete2

        // Then: The filled positions count should be 2
        XCTAssertEqual(stuntGroup.filledPositionsCount, 2)
    }

    func test_filledPositionsCount_withAllAthletes_returnsFive() {
        // Given: A stunt group with all positions filled
        stuntGroup.flyer = athlete1
        stuntGroup.spotter = athlete2
        stuntGroup.mainBase = athlete3
        stuntGroup.sideBase = Athlete(context: testContext) // Another athlete
        stuntGroup.frontSpot = Athlete(context: testContext) // And another

        // Then: The filled positions count should be 5
        XCTAssertEqual(stuntGroup.filledPositionsCount, 5)
    }

    // MARK: - athlete(for:) Tests

    func test_athleteForPositionKey_withValidKey_returnsCorrectAthlete() {
        // Given: An athlete is assigned to the flyer position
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
        stuntGroup.flyer = athlete1

        // When: We request an athlete for a non-existent key
        let foundAthlete = stuntGroup.athlete(for: "invalid_key")

        // Then: The result should be nil
        XCTAssertNil(foundAthlete)
    }

    func test_athleteForPositionKey_withUnassignedPosition_returnsNil() {
        // Given: A stunt group where the side base is not assigned
        stuntGroup.flyer = athlete1

        // When: We request the athlete for the "sideBase" key
        let foundAthlete = stuntGroup.athlete(for: "sideBase")

        // Then: The result should be nil
        XCTAssertNil(foundAthlete)
    }
}