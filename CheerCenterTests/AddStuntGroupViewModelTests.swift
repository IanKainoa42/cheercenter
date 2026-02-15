// swiftlint:disable force_try force_unwrapping force_cast
import CoreData
import XCTest

@testable import CheerCenter

// MARK: - Mock StuntGroupViewModel

/// A mock version of `StuntGroupViewModel` to control its behavior during tests.
@MainActor
class MockStuntGroupViewModel: StuntGroupViewModel {
    var addStuntGroupCallCount = 0
    var updateStuntGroupCallCount = 0
    var shouldThrowError = false

    var receivedGroupName: String?
    var receivedFlyer: Athlete?
    var receivedUpdatedStuntGroup: StuntGroup?
    var receivedUpdatedGroupName: String?

    override func addStuntGroup(
        flyer: Athlete?,
        spotter: Athlete?,
        mainBase: Athlete?,
        sideBase: Athlete?,
        frontSpot: Athlete?,
        groupName: String?,
        forSkill skill: Skill? = nil
    ) async throws {
        addStuntGroupCallCount += 1
        receivedGroupName = groupName
        receivedFlyer = flyer

        if shouldThrowError {
            throw StuntGroupError.creationFailed(
                NSError(domain: "MockError", code: 500, userInfo: nil))
        }
    }

    override func updateStuntGroup(
        _ stuntGroup: StuntGroup,
        name: String,
        flyer: Athlete?,
        spotter: Athlete?,
        mainBase: Athlete?,
        sideBase: Athlete?,
        frontSpot: Athlete?
    ) async throws {
        updateStuntGroupCallCount += 1
        receivedUpdatedStuntGroup = stuntGroup
        receivedUpdatedGroupName = name
        receivedFlyer = flyer

        if shouldThrowError {
            throw StuntGroupError.updateFailed(
                NSError(
                    domain: "MockError", code: 500,
                    userInfo: [NSLocalizedDescriptionKey: "Failed to save changes."]))
        }
    }

    /// Helper to inject mock athletes into the ViewModel.
    func setMockAthletes(_ athletes: [Athlete]) {
        self.athletes = athletes
    }
}

// MARK: - AddStuntGroupViewModel Tests

@MainActor
final class AddStuntGroupViewModelTests: XCTestCase {
    private var testContext: NSManagedObjectContext!
    private var mockStuntGroupVM: MockStuntGroupViewModel!
    private var sut: AddStuntGroupViewModel!

    // Test data
    private var team: Team!
    private var athlete1: Athlete!
    private var athlete2: Athlete!
    private var athlete3: Athlete!

    override func setUp() {
        super.setUp()
        testContext = SharedTestCoreDataStack.shared.managedObjectContext
        try? SharedTestCoreDataStack.shared.clearAllData()
        mockStuntGroupVM = MockStuntGroupViewModel(
            coreDataService: BaseCoreDataService(context: testContext))

        let stack = SharedTestCoreDataStack.shared
        // Create test data
        team = stack.createTestTeam(name: "Test Team")
        athlete1 = stack.createTestAthlete(name: "Athlete One", team: team)
        athlete2 = stack.createTestAthlete(name: "Athlete Two", team: team)
        athlete3 = stack.createTestAthlete(name: "Athlete Three", team: team)

        try! testContext.save()

        // Configure the mock and create the SUT (System Under Test)
        mockStuntGroupVM.setMockAthletes([athlete1, athlete2, athlete3])
        sut = AddStuntGroupViewModel(
            team: team,
            stuntGroupViewModel: mockStuntGroupVM
        )
    }

    override func tearDown() {
        try? SharedTestCoreDataStack.shared.clearAllData()
        testContext = nil
        mockStuntGroupVM = nil
        sut = nil
        team = nil
        athlete1 = nil
        athlete2 = nil
        athlete3 = nil
        super.tearDown()
        testContext?.reset()
    }

    // MARK: - Tests

    func test_initialization_setsUpPropertiesCorrectly() {
        // Then
        XCTAssertEqual(sut.team.objectID, team.objectID)
        XCTAssertEqual(sut.availableAthletes.count, 3)
        // ViewState is idle when not loading and no error
        XCTAssertFalse(sut.viewState.isLoading, "Initial view state should not be loading")
        XCTAssertNil(sut.viewState.error, "Initial view state should have no error")
        XCTAssertFalse(sut.hasAnyAssignments)
    }

    func test_createStuntGroup_withInvalidState_setsValidationError() async {
        // Given: The form state is invalid (e.g., missing required athletes)
        sut.stuntGroupState.selectedFlyer = nil  // Ensure it's invalid

        // When: We try to create the stunt group
        await sut.createStuntGroup()

        // Then: The operation should fail, and the view state should be an error
        XCTAssertFalse(sut.shouldDismiss, "shouldDismiss should be false on validation failure.")
        XCTAssertNotNil(sut.viewState.error, "ViewState should have an error message")
        XCTAssertTrue(sut.viewState.showingError, "ViewState should be showing error")
        XCTAssertTrue(
            sut.viewState.error?.localizedDescription.contains(
                "A stunt group requires at least a flyer, a spotter, and a main base.") ?? false,
            "View state should be a validation error.")
        XCTAssertEqual(
            mockStuntGroupVM.addStuntGroupCallCount, 0,
            "addStuntGroup should not be called if validation fails.")
    }

    func test_createStuntGroup_whenSaveSucceeds_setsShouldDismissToTrue() async {
        // Given: The form state is valid
        sut.stuntGroupState.selectedFlyer = athlete1
        sut.stuntGroupState.selectedSpotter = athlete2
        sut.stuntGroupState.selectedMainBase = athlete3
        sut.stuntGroupState.groupName = "Test Group"

        // And the underlying save operation will succeed
        mockStuntGroupVM.shouldThrowError = false

        // When: We create the stunt group
        await sut.createStuntGroup()

        // Then: The operation should succeed, and the view state should return to idle
        XCTAssertTrue(sut.shouldDismiss, "shouldDismiss should be true on success.")
        XCTAssertFalse(sut.viewState.isLoading, "ViewState should not be loading after success")
        XCTAssertNil(
            sut.viewState.error, "ViewState should have no error message after success")
        XCTAssertEqual(
            mockStuntGroupVM.addStuntGroupCallCount, 1, "addStuntGroup should be called once.")
        XCTAssertEqual(mockStuntGroupVM.receivedFlyer?.objectID, athlete1.objectID)
    }

    func test_createStuntGroup_whenSaveFails_setsSaveError() async {
        // Given: The form state is valid
        sut.stuntGroupState.selectedFlyer = athlete1
        sut.stuntGroupState.selectedSpotter = athlete2
        sut.stuntGroupState.selectedMainBase = athlete3

        // But the underlying save operation will fail
        mockStuntGroupVM.shouldThrowError = true

        // When: We create the stunt group
        await sut.createStuntGroup()

        // Then: The operation should fail, and the view state should be a save error
        XCTAssertFalse(sut.shouldDismiss, "shouldDismiss should be false on save failure.")
        XCTAssertEqual(
            mockStuntGroupVM.addStuntGroupCallCount, 1, "addStuntGroup should still be called.")

        // Verify the viewState has an error
        XCTAssertNotNil(sut.viewState.error, "ViewState should have an error message")
        XCTAssertTrue(sut.viewState.showingError, "ViewState should be showing error")
        XCTAssertTrue(
            sut.viewState.error?.localizedDescription.contains("Failed to create stunt group")
                ?? false, "Error message should contain 'Failed to create stunt group'")
    }
}
