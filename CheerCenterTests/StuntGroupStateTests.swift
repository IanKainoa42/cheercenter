import XCTest
import CoreData
@testable import CheerCenter

@MainActor
final class StuntGroupStateTests: XCTestCase {

    private var testContext: NSManagedObjectContext!
    private var state: StuntGroupState!

    // Mock athlete IDs
    private var athlete1ID: NSManagedObjectID!
    private var athlete2ID: NSManagedObjectID!
    private var athlete3ID: NSManagedObjectID!
    private var athlete4ID: NSManagedObjectID!

    override func setUp() {
        super.setUp()
        testContext = SharedTestCoreDataStack.shared.managedObjectContext
        state = StuntGroupState()

        // Create a test team first
        let team = SharedTestCoreDataStack.shared.createTestTeam(name: "Test Team")
        
        // Create mock athletes and get their permanent IDs for testing
        let athlete1 = SharedTestCoreDataStack.shared.createTestAthlete(name: "Flyer Athlete", team: team)
        let athlete2 = SharedTestCoreDataStack.shared.createTestAthlete(name: "Spotter Athlete", team: team)
        let athlete3 = SharedTestCoreDataStack.shared.createTestAthlete(name: "Base Athlete", team: team)
        let athlete4 = SharedTestCoreDataStack.shared.createTestAthlete(name: "Other Athlete", team: team)

        // Add a helper to get the athlete object back from an ID
        func getAthlete(from id: NSManagedObjectID) -> Athlete {
            // swiftlint:disable:next force_try
            try! testContext.existingObject(with: id) as! Athlete // This is one of the few places a force-try/cast is okay in tests, as failure indicates a fundamental setup problem.
        }
        
        try! testContext.save()

        athlete1ID = athlete1.objectID
        athlete2ID = athlete2.objectID
        athlete3ID = athlete3.objectID
        athlete4ID = athlete4.objectID
    }

    override func tearDown() {
        testContext = nil
        state = nil
        athlete1ID = nil
        athlete2ID = nil
        athlete3ID = nil
        athlete4ID = nil
        try? SharedTestCoreDataStack.shared.clearAllData()
        super.tearDown()
    }

    // MARK: - isFormValid Tests

    func test_isFormValid_withMinimumAthletes_returnsTrue() {
        // Given: A flyer, spotter, and one base are assigned
        state.selectedFlyerId = athlete1ID
        state.selectedSpotterId = athlete2ID
        state.selectedMainBaseId = athlete3ID

        // Then: The form should be valid
        XCTAssertTrue(state.isFormValid, "Form should be valid with a flyer, spotter, and one base.")
    }

    func test_isFormValid_withMissingFlyer_returnsFalse() {
        // Given: A spotter and base are assigned, but no flyer
        state.selectedSpotterId = athlete2ID
        state.selectedMainBaseId = athlete3ID

        // Then: The form should be invalid
        XCTAssertFalse(state.isFormValid, "Form should be invalid without a flyer.")
    }

    func test_isFormValid_withMissingSpotter_returnsFalse() {
        // Given: A flyer and base are assigned, but no spotter
        state.selectedFlyerId = athlete1ID
        state.selectedMainBaseId = athlete3ID

        // Then: The form should be invalid
        XCTAssertFalse(state.isFormValid, "Form should be invalid without a spotter.")
    }

    func test_isFormValid_withMissingBase_returnsFalse() {
        // Given: A flyer and spotter are assigned, but no bases
        state.selectedFlyerId = athlete1ID
        state.selectedSpotterId = athlete2ID

        // Then: The form should be invalid
        XCTAssertFalse(state.isFormValid, "Form should be invalid without at least one base.")
    }

    // MARK: - hasDuplicateAssignments Tests

    func test_hasDuplicateAssignments_withSameAthleteInTwoRoles_returnsTrue() {
        // Given: The same athlete is assigned as flyer and spotter
        state.selectedFlyerId = athlete1ID
        state.selectedSpotterId = athlete1ID // Duplicate
        state.selectedMainBaseId = athlete2ID

        // Then: Duplicate assignments should be detected
        XCTAssertTrue(state.hasDuplicateAssignments, "Should detect duplicate assignments.")
        XCTAssertFalse(state.isFormValid, "Form should be invalid when there are duplicate assignments.")
    }

    func test_hasDuplicateAssignments_withNoDuplicates_returnsFalse() {
        // Given: All assigned athletes are unique
        state.selectedFlyerId = athlete1ID
        state.selectedSpotterId = athlete2ID
        state.selectedMainBaseId = athlete3ID

        // Then: No duplicates should be detected
        XCTAssertFalse(state.hasDuplicateAssignments, "Should not detect duplicates for unique assignments.")
    }

    // MARK: - validationErrorMessage Tests

    func test_validationErrorMessage_forDuplicates_returnsCorrectMessage() {
        // Given: A duplicate assignment exists
        state.selectedFlyerId = athlete1ID
        state.selectedSpotterId = athlete1ID // Duplicate

        // Then: The error message should be about duplicates
        XCTAssertEqual(state.validationErrorMessage, "Each athlete can only be assigned to one position.")
    }

    func test_validationErrorMessage_forMissingRequired_returnsCorrectMessage() {
        // Given: A required position (e.g., flyer) is missing
        state.selectedSpotterId = athlete2ID
        state.selectedMainBaseId = athlete3ID

        // Then: The error message should be about missing required positions
        XCTAssertEqual(state.validationErrorMessage, "A stunt group requires at least a flyer, a spotter, and one base.")
    }

    // MARK: - isAthleteSelectedInOtherPosition Tests

    func test_isAthleteSelectedInOtherPosition_whenAthleteIsInAnotherRole_returnsTrue() {
        // Given: An athlete is assigned to the flyer position
        state.selectedFlyerId = athlete1ID

        // When: We check if the same athlete is selected in another position, excluding the spotter role
        let isSelected = state.isAthleteSelectedInOtherPosition(athlete1ID, excluding: .spotter)

        // Then: It should return true because the athlete is in the flyer role
        XCTAssertTrue(isSelected, "Should return true when the athlete is in a different role.")
    }

    func test_isAthleteSelectedInOtherPosition_whenAthleteIsNotInAnotherRole_returnsFalse() {
        // Given: Two different athletes are assigned to two roles
        state.selectedFlyerId = athlete1ID
        state.selectedSpotterId = athlete2ID

        // When: We check if a third, unassigned athlete is in any other role
        let isSelected = state.isAthleteSelectedInOtherPosition(athlete3ID, excluding: .mainBase)

        // Then: It should return false
        XCTAssertFalse(isSelected, "Should return false when the athlete is not in any other role.")
    }

    func test_isAthleteSelectedInOtherPosition_whenAthleteIsInExcludedRoleOnly_returnsFalse() {
        // Given: An athlete is assigned only to the flyer position
        state.selectedFlyerId = athlete1ID

        // When: We check if that athlete is in another position, while excluding the flyer role itself
        let isSelected = state.isAthleteSelectedInOtherPosition(athlete1ID, excluding: .flyer)

        // Then: It should return false because the athlete's only role was excluded from the check
        XCTAssertFalse(isSelected, "Should return false when the athlete is only in the excluded role.")
    }

    // MARK: - updateGroupName Tests

    func test_updateGroupName_withValidFlyer_setsNameToFlyerName() {
        // Given: A flyer with a valid name
        let flyer = try! testContext.existingObject(with: athlete1ID) as! Athlete // Again, acceptable in test setup.
        flyer.name = "Taylor"

        // When: The group name is updated from the flyer
        state.updateGroupName(from: flyer)

        // Then: The group name should match the flyer's name
        XCTAssertEqual(state.groupName, "Taylor")
    }

    func test_updateGroupName_withNilFlyer_setsToDefaultName() {
        // Given: The group name is something custom
        state.groupName = "Custom Name"

        // When: The group name is updated with a nil flyer
        state.updateGroupName(from: nil)

        // Then: The group name should be reset to the default
        XCTAssertEqual(state.groupName, StuntGroupState.defaultGroupName)
    }

    // MARK: - init(from:) Tests

    func test_initFromStuntGroup_populatesStateCorrectly() {
        // Given: A fully populated StuntGroup
        let stuntGroup = StuntGroup(context: testContext)
        stuntGroup.name = "Varsity Elite"

        stuntGroup.flyer = try? testContext.existingObject(with: athlete1ID) as? Athlete
        stuntGroup.spotter = try? testContext.existingObject(with: athlete2ID) as? Athlete
        stuntGroup.mainBase = try? testContext.existingObject(with: athlete3ID) as? Athlete

        // When: A new StuntGroupState is initialized from the stunt group
        let newState = StuntGroupState(from: stuntGroup)

        // Then: The state's properties should match the stunt group's properties
        XCTAssertEqual(newState.groupName, "Varsity Elite")
        XCTAssertEqual(newState.selectedFlyerId, athlete1ID)
        XCTAssertEqual(newState.selectedSpotterId, athlete2ID)
        XCTAssertEqual(newState.selectedMainBaseId, athlete3ID)
        XCTAssertNil(newState.selectedSideBaseId)
    }

    // MARK: - clearAllSelections Tests

    func test_clearAllSelections_resetsAllProperties() {
        // Given: A state with selections
        state.selectedFlyerId = athlete1ID
        state.selectedSpotterId = athlete2ID
        state.groupName = "My Group"

        // When: All selections are cleared
        state.clearAllSelections()

        // Then: All properties should be reset to their default values
        XCTAssertNil(state.selectedFlyerId)
        XCTAssertNil(state.selectedSpotterId)
        XCTAssertEqual(state.groupName, StuntGroupState.defaultGroupName)
        XCTAssertFalse(state.hasAnyAssignments)
    }
}