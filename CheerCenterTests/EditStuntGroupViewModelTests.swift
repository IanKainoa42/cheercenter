// swiftlint:disable force_try force_unwrapping force_cast
import CoreData
import XCTest

@testable import CheerCenter

@MainActor
final class EditStuntGroupViewModelTests: XCTestCase {
    private var testContext: NSManagedObjectContext!
    private var mockStuntGroupVM: MockStuntGroupViewModel!
    private var sut: EditStuntGroupViewModel!

    // Test data
    private var team: Team!
    private var stuntGroup: StuntGroup!
    private var athlete1: Athlete!
    private var athlete2: Athlete!
    private var athlete3: Athlete!

    override func setUp() {
        super.setUp()
        testContext = SharedTestCoreDataStack.shared.managedObjectContext
        mockStuntGroupVM = MockStuntGroupViewModel(
            coreDataService: BaseCoreDataService(context: testContext))

        let stack = SharedTestCoreDataStack.shared
        // Create test data
        team = stack.createTestTeam(name: "Test Team")
        athlete1 = stack.createTestAthlete(name: "Athlete One", team: team)
        athlete2 = stack.createTestAthlete(name: "Athlete Two", team: team)
        athlete3 = stack.createTestAthlete(name: "Athlete Three", team: team)

        stuntGroup = StuntGroup(context: testContext)
        stuntGroup.id = UUID()
        stuntGroup.name = "Original Group Name"
        stuntGroup.createdDate = Date()
        stuntGroup.team = team
        stuntGroup.flyer = athlete1

        try! testContext.save()

        // Configure the mock and create the SUT (System Under Test)
        mockStuntGroupVM.setMockAthletes([athlete1, athlete2, athlete3])
        sut = EditStuntGroupViewModel(
            stuntGroup: stuntGroup,
            stuntGroupViewModel: mockStuntGroupVM
        )
    }

    override func tearDown() {
        try? SharedTestCoreDataStack.shared.clearAllData()
        testContext = nil
        mockStuntGroupVM = nil
        sut = nil
        team = nil
        stuntGroup = nil
        athlete1 = nil
        athlete2 = nil
        athlete3 = nil
        super.tearDown()
        testContext?.reset()
    }

    // MARK: - Tests

    func test_initialization_populatesStateFromStuntGroup() {
        // Then: The initial state should be populated from the provided stunt group.
        XCTAssertEqual(sut.stuntGroupState.groupName, "Original Group Name")
        XCTAssertEqual(sut.stuntGroupState.selectedFlyer, athlete1)
        XCTAssertNil(sut.stuntGroupState.selectedSpotter)
        // ViewState is idle when not loading and no error
        XCTAssertFalse(sut.viewState.isLoading, "ViewState should not be loading initially")
        XCTAssertNil(sut.viewState.error, "ViewState should have no error message initially")
    }

    func test_saveChanges_withInvalidState_setsValidationError() async {
        // Given: The form state is made invalid (e.g., removing a required athlete)
        sut.stuntGroupState.selectedFlyer = nil  // Flyer is required

        // When: We try to save changes
        await sut.saveChanges()

        // Then: The operation should fail, and the view state should be a validation error
        XCTAssertFalse(sut.shouldDismiss, "shouldDismiss should be false on validation failure.")
        XCTAssertNotNil(sut.viewState.error, "ViewState should have an error message")
        XCTAssertTrue(sut.viewState.showingError, "ViewState should be showing error")
        XCTAssertTrue(
            sut.viewState.error?.localizedDescription.contains(
                "A stunt group requires at least a flyer, a spotter, and a main base.") ?? false,
            "Error message should contain validation message")
        XCTAssertEqual(
            mockStuntGroupVM.updateStuntGroupCallCount, 0,
            "updateStuntGroup should not be called if validation fails.")
    }

    func test_saveChanges_whenSaveSucceeds_setsShouldDismissToTrue() async {
        // Given: The form state is valid
        sut.stuntGroupState.selectedFlyer = athlete1
        sut.stuntGroupState.selectedSpotter = athlete2
        sut.stuntGroupState.selectedMainBase = athlete3
        sut.stuntGroupState.groupName = "Updated Group Name"

        // And the underlying save operation will succeed
        mockStuntGroupVM.shouldThrowError = false

        // When: We save the changes
        await sut.saveChanges()

        // Then: The operation should succeed, and the view state should return to idle
        XCTAssertTrue(sut.shouldDismiss, "shouldDismiss should be true on success.")
        XCTAssertFalse(sut.viewState.isLoading, "ViewState should not be loading after success")
        XCTAssertNil(
            sut.viewState.error, "ViewState should have no error message after success")
        XCTAssertEqual(
            mockStuntGroupVM.updateStuntGroupCallCount, 1, "updateStuntGroup should be called once."
        )
        XCTAssertEqual(mockStuntGroupVM.receivedUpdatedStuntGroup?.objectID, stuntGroup.objectID)
        XCTAssertEqual(mockStuntGroupVM.receivedUpdatedGroupName, "Updated Group Name")
        XCTAssertEqual(mockStuntGroupVM.receivedFlyer?.objectID, athlete1.objectID)
    }

    func test_saveChanges_whenSaveFails_setsSaveError() async {
        // Given: The form state is valid
        sut.stuntGroupState.selectedFlyer = athlete1
        sut.stuntGroupState.selectedSpotter = athlete2
        sut.stuntGroupState.selectedMainBase = athlete3

        // But the underlying save operation will fail
        mockStuntGroupVM.shouldThrowError = true

        // When: We save the changes
        await sut.saveChanges()

        // Then: The operation should fail, and the view state should be a save error
        XCTAssertFalse(sut.shouldDismiss, "shouldDismiss should be false on save failure.")
        XCTAssertEqual(
            mockStuntGroupVM.updateStuntGroupCallCount, 1,
            "updateStuntGroup should still be called.")

        // Verify the viewState has an error
        XCTAssertNotNil(sut.viewState.error, "ViewState should have an error message")
        XCTAssertTrue(sut.viewState.showingError, "ViewState should be showing error")
        XCTAssertTrue(
            sut.viewState.error?.localizedDescription.contains("Failed to save changes") ?? false
                || sut.viewState.error?.localizedDescription.contains("Database error")
                    ?? false, "Error message should indicate a save failure")
    }
}
