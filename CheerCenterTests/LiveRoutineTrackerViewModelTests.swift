import CheerRulesKit
import CoreData
import XCTest

@testable import CheerCenter

@MainActor
final class LiveRoutineTrackerViewModelTests: XCTestCase {
    private var testContext: NSManagedObjectContext!
    private var sut: LiveRoutineTrackerViewModel!
    private var skill1: Skill!
    private var skill2: Skill!

    override func setUp() {
        super.setUp()
        testContext = SharedTestCoreDataStack.shared.managedObjectContext
        sut = LiveRoutineTrackerViewModel()

        // Create skills
        skill1 = Skill(context: testContext)
        skill1.name = "Skill 1"
        skill1.id = UUID()

        skill2 = Skill(context: testContext)
        skill2.name = "Skill 2"
        skill2.id = UUID()

        try? testContext.save()
    }

    override func tearDown() {
        try? SharedTestCoreDataStack.shared.clearAllData()
        testContext = nil
        sut = nil
        skill1 = nil
        skill2 = nil
        super.tearDown()
    }

    func test_latestMistake_returnsCorrectMistake() {
        // Given
        sut.skillTapped(skill1)

        // When
        let latest = sut.latestMistake(for: skill1)

        // Then
        XCTAssertNotNil(latest)
        XCTAssertEqual(latest?.skill?.objectID, skill1.objectID)
    }

    func test_latestMistake_returnsLastMistake_whenMultipleExist() {
        // Given
        sut.skillTapped(skill1)
        let firstMistakeID = sut.partialMistakes.last?.id

        sut.skillTapped(skill1)
        let secondMistakeID = sut.partialMistakes.last?.id

        // When
        let latest = sut.latestMistake(for: skill1)

        // Then
        XCTAssertNotNil(latest)
        XCTAssertEqual(latest?.id, secondMistakeID)
        XCTAssertNotEqual(latest?.id, firstMistakeID)
    }

    func test_latestMistake_returnsNil_whenNoMistakeForSkill() {
        // Given
        sut.skillTapped(skill1)

        // When
        let latest = sut.latestMistake(for: skill2)

        // Then
        XCTAssertNil(latest)
    }

    func test_deleteMistake_updatesState() {
        // Given
        sut.skillTapped(skill1)
        guard let mistake = sut.latestMistake(for: skill1) else {
            XCTFail("Mistake should exist")
            return
        }

        // When
        sut.deleteMistake(mistake)

        // Then
        XCTAssertNil(sut.latestMistake(for: skill1))
        XCTAssertEqual(sut.mistakeCount(for: skill1), 0)
    }

    func test_updateMistake_updatesState() {
        // Given
        sut.skillTapped(skill1)
        guard let mistake = sut.latestMistake(for: skill1) else {
            XCTFail("Mistake should exist")
            return
        }

        let newType = PerformanceStatus.athleteFall

        // When
        sut.updateMistake(mistake, type: newType, athlete: nil, group: nil)

        // Then
        let updated = sut.latestMistake(for: skill1)
        XCTAssertEqual(updated?.mistakeType, newType)
    }
}
