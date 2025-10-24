import XCTest
import CoreData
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
            throw StuntGroupError.coreDataError(NSError(domain: "MockError", code: 500, userInfo: nil))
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
            throw StuntGroupError.coreDataError(NSError(domain: "MockError", code: 500, userInfo: [NSLocalizedDescriptionKey: "Failed to save changes."]))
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
        mockStuntGroupVM = MockStuntGroupViewModel(coreDataService: BaseCoreDataService(context: testContext))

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
        XCTAssertEqual(sut.viewState, .idle, "Initial view state should be idle.")
        XCTAssertFalse(sut.hasAnyAssignments)
    }

    func test_createStuntGroup_withInvalidState_setsValidationError() async {
        // Given: The form state is invalid (e.g., missing required athletes)
        sut.stuntGroupState.selectedFlyerId = nil // Ensure it's invalid

        // When: We try to create the stunt group
        await sut.createStuntGroup()

        // Then: The operation should fail, and the view state should be an error
        XCTAssertFalse(sut.shouldDismiss, "shouldDismiss should be false on validation failure.")
        XCTAssertEqual(sut.viewState, .validationError("A stunt group requires at least a flyer, a spotter, and one base."), "View state should be a validation error.")
        XCTAssertEqual(mockStuntGroupVM.addStuntGroupCallCount, 0, "addStuntGroup should not be called if validation fails.")
    }

    func test_createStuntGroup_whenSaveSucceeds_setsShouldDismissToTrue() async {
        // Given: The form state is valid
        sut.stuntGroupState.selectedFlyerId = athlete1.objectID
        sut.stuntGroupState.selectedSpotterId = athlete2.objectID
        sut.stuntGroupState.selectedMainBaseId = athlete3.objectID
        sut.stuntGroupState.groupName = "Test Group"
        
        // And the underlying save operation will succeed
        mockStuntGroupVM.shouldThrowError = false

        // When: We create the stunt group
        await sut.createStuntGroup()

        // Then: The operation should succeed, and the view state should return to idle
        XCTAssertTrue(sut.shouldDismiss, "shouldDismiss should be true on success.")
        XCTAssertEqual(sut.viewState, .idle, "View state should return to idle on success.")
        XCTAssertEqual(mockStuntGroupVM.addStuntGroupCallCount, 1, "addStuntGroup should be called once.")
        XCTAssertEqual(mockStuntGroupVM.receivedGroupName, "Test Group")
        XCTAssertEqual(mockStuntGroupVM.receivedFlyer?.objectID, athlete1.objectID)
    }

    func test_createStuntGroup_whenSaveFails_setsSaveError() async {
        // Given: The form state is valid
        sut.stuntGroupState.selectedFlyerId = athlete1.objectID
        sut.stuntGroupState.selectedSpotterId = athlete2.objectID
        sut.stuntGroupState.selectedMainBaseId = athlete3.objectID
        
        // But the underlying save operation will fail
        mockStuntGroupVM.shouldThrowError = true

        // When: We create the stunt group
        await sut.createStuntGroup()

        // Then: The operation should fail, and the view state should be a save error
        XCTAssertFalse(sut.shouldDismiss, "shouldDismiss should be false on save failure.")
        XCTAssertEqual(mockStuntGroupVM.addStuntGroupCallCount, 1, "addStuntGroup should still be called.")
        
        // Verify the viewState is a saveError
        if case .saveError(let message) = sut.viewState {
            // We can check parts of the message if we want, or just that it's the right error type.
            XCTAssertTrue(message.contains("Database error"))
        } else {
            XCTFail("Expected viewState to be .saveError, but it was \(sut.viewState)")
        }
    }
}