// swiftlint:disable force_try force_unwrapping force_cast
import CoreData
import XCTest

@testable import CheerCenter

@MainActor
final class StuntGroupStateTests: XCTestCase {
    private var testContext: NSManagedObjectContext!
    private var state: StuntGroupState!

    // Mock athletes
    private var athlete1: Athlete!
    private var athlete2: Athlete!
    private var athlete3: Athlete!
    private var athlete4: Athlete!
    private var team: Team!

    override func setUp() {
        super.setUp()
        testContext = SharedTestCoreDataStack.shared.managedObjectContext
        state = StuntGroupState()

        // Create a test team and mock athlete objects to get their IDs.
        // The objects themselves are not needed for most tests, only their IDs.
        team = SharedTestCoreDataStack.shared.createTestTeam(name: "Test Team")
        let athlete1 = SharedTestCoreDataStack.shared.createTestAthlete(
            name: "Flyer Athlete", team: team)
        let athlete2 = SharedTestCoreDataStack.shared.createTestAthlete(
            name: "Spotter Athlete", team: team)
        let athlete3 = SharedTestCoreDataStack.shared.createTestAthlete(
            name: "Base Athlete", team: team)
        let athlete4 = SharedTestCoreDataStack.shared.createTestAthlete(
            name: "Other Athlete", team: team)

        try! testContext.save()

        self.athlete1 = athlete1
        self.athlete2 = athlete2
        self.athlete3 = athlete3
        self.athlete4 = athlete4
    }

    override func tearDown() {
        testContext = nil
        state = nil
        athlete1 = nil
        athlete2 = nil
        athlete3 = nil
        athlete4 = nil
        team = nil
        try? SharedTestCoreDataStack.shared.clearAllData()
        testContext?.reset()
        super.tearDown()
    }

    // MARK: - isFormValid Tests

    func test_isFormValid_withMinimumAthletes_returnsTrue() {
        // Given: A flyer, spotter, and one base are assigned
        state.selectedFlyer = athlete1
        state.selectedSpotter = athlete2
        state.selectedMainBase = athlete3

        // Then: The form should be valid
        XCTAssertTrue(
            state.isFormValid, "Form should be valid with a flyer, spotter, and one base.")
    }

    func test_isFormValid_withMissingFlyer_returnsFalse() {
        // Given: A spotter and base are assigned, but no flyer
        state.selectedSpotter = athlete2
        state.selectedMainBase = athlete3

        // Then: The form should be invalid
        XCTAssertFalse(state.isFormValid, "Form should be invalid without a flyer.")
    }

    func test_isFormValid_withMissingSpotter_returnsFalse() {
        // Given: A flyer and base are assigned, but no spotter
        state.selectedFlyer = athlete1
        state.selectedMainBase = athlete3

        // Then: The form should be invalid
        XCTAssertFalse(state.isFormValid, "Form should be invalid without a spotter.")
    }

    func test_isFormValid_withMissingBase_returnsFalse() {
        // Given: A flyer and spotter are assigned, but no bases
        state.selectedFlyer = athlete1
        state.selectedSpotter = athlete2

        // Then: The form should be invalid
        XCTAssertFalse(state.isFormValid, "Form should be invalid without at least one base.")
    }

    // MARK: - hasDuplicateAssignments Tests

    func test_hasDuplicateAssignments_withSameAthleteInTwoRoles_returnsTrue() {
        // Given: The same athlete is assigned as flyer and spotter
        state.selectedFlyer = athlete1
        state.selectedSpotter = athlete1  // Duplicate
        state.selectedMainBase = athlete2

        // Then: Duplicate assignments should be detected
        XCTAssertTrue(state.hasDuplicateAssignments, "Should detect duplicate assignments.")
        XCTAssertFalse(
            state.isFormValid, "Form should be invalid when there are duplicate assignments.")
    }

    func test_hasDuplicateAssignments_withNoDuplicates_returnsFalse() {
        // Given: All assigned athletes are unique
        state.selectedFlyer = athlete1
        state.selectedSpotter = athlete2
        state.selectedMainBase = athlete3

        // Then: No duplicates should be detected
        XCTAssertFalse(
            state.hasDuplicateAssignments, "Should not detect duplicates for unique assignments.")
    }

    // MARK: - validationErrorMessage Tests

    func test_validationErrorMessage_forDuplicates_returnsCorrectMessage() {
        // Given: A duplicate assignment exists
        state.selectedFlyer = athlete1
        state.selectedSpotter = athlete1  // Duplicate

        // Then: The error message should be about duplicates
        XCTAssertEqual(
            state.validationErrorMessage, "Each athlete can only be assigned to one position.")
    }

    func test_validationErrorMessage_forMissingRequired_returnsCorrectMessage() {
        // Given: A required position (e.g., flyer) is missing
        state.selectedSpotter = athlete2
        state.selectedMainBase = athlete3

        // Then: The error message should be about missing required positions
        XCTAssertEqual(
            state.validationErrorMessage,
            "A stunt group requires at least a flyer, a spotter, and a main base.")
    }

    // MARK: - isAthleteSelectedInOtherPosition Tests

    func test_isAthleteSelectedInOtherPosition_whenAthleteIsInAnotherRole_returnsTrue() {
        // Given: An athlete is assigned to the flyer position
        state.selectedFlyer = athlete1

        // When: We check if the same athlete is selected in another position, excluding the spotter role
        let isSelected = state.isAthleteSelectedInOtherPosition(athlete1, excluding: .spotter)

        // Then: It should return true because the athlete is in the flyer role
        XCTAssertTrue(isSelected, "Should return true when the athlete is in a different role.")
    }

    func test_isAthleteSelectedInOtherPosition_whenAthleteIsNotInAnotherRole_returnsFalse() {
        // Given: Two different athletes are assigned to two roles
        state.selectedFlyer = athlete1
        state.selectedSpotter = athlete2

        // When: We check if a third, unassigned athlete is in any other role
        let isSelected = state.isAthleteSelectedInOtherPosition(athlete3, excluding: .mainBase)

        // Then: It should return false
        XCTAssertFalse(isSelected, "Should return false when the athlete is not in any other role.")
    }

    func test_isAthleteSelectedInOtherPosition_whenAthleteIsInExcludedRoleOnly_returnsFalse() {
        // Given: An athlete is assigned only to the flyer position
        state.selectedFlyer = athlete1

        // When: We check if that athlete is in another position, while excluding the flyer role itself
        let isSelected = state.isAthleteSelectedInOtherPosition(athlete1, excluding: .flyer)

        // Then: It should return false because the athlete's only role was excluded from the check
        XCTAssertFalse(
            isSelected, "Should return false when the athlete is only in the excluded role.")
    }

    // MARK: - updateGroupName Tests

    func test_updateGroupName_withValidFlyer_setsNameToFlyerName() {
        // Given: A flyer with a valid name
        let flyer = SharedTestCoreDataStack.shared.createTestAthlete(name: "Taylor", team: team)
        flyer.name = "Taylor"

        // When: The group name is updated from the flyer
        state.updateGroupName(from: flyer)

        // Then: The group name should match the flyer's formatted name
        XCTAssertEqual(state.groupName, "Taylor's Group")
    }

    func test_updateGroupName_withNilFlyer_setsToDefaultName() {
        // Given: The group name is something custom
        state.groupName = "Custom Name"

        // When: The group name is updated with a nil flyer
        state.updateGroupName(from: nil)

        // Then: The group name should be reset to "Unassigned Group" (via StuntGroupNamingUtils)
        XCTAssertEqual(state.groupName, "Unassigned Group")
    }

    // MARK: - init(from:) Tests

    func test_initFromStuntGroup_populatesStateCorrectly() {
        // Given: A fully populated StuntGroup
        let stuntGroup = StuntGroup(context: testContext)
        stuntGroup.id = UUID()
        stuntGroup.name = "Varsity Elite"
        stuntGroup.createdDate = Date()

        stuntGroup.flyer = athlete1
        stuntGroup.spotter = athlete2
        stuntGroup.mainBase = athlete3

        // When: A new StuntGroupState is initialized from the stunt group
        let newState = StuntGroupState(from: stuntGroup)

        // Then: The state's properties should match the stunt group's properties
        XCTAssertEqual(newState.groupName, "Varsity Elite")
        XCTAssertEqual(newState.selectedFlyer, athlete1)
        XCTAssertEqual(newState.selectedSpotter, athlete2)
        XCTAssertEqual(newState.selectedMainBase, athlete3)
        XCTAssertNil(newState.selectedSideBase)
    }

    // MARK: - clearAllSelections Tests

    func test_clearAllSelections_resetsAllProperties() {
        // Given: A state with selections
        state.selectedFlyer = athlete1
        state.selectedSpotter = athlete2
        state.groupName = "My Group"

        // When: All selections are cleared
        state.clearAllSelections()

        // Then: All properties should be reset to their default values
        XCTAssertNil(state.selectedFlyer)
        XCTAssertNil(state.selectedSpotter)
        XCTAssertEqual(state.groupName, StuntGroupState.defaultGroupName)
        XCTAssertFalse(state.hasAnyAssignments)
    }
}
