// swiftlint:disable force_try force_unwrapping force_cast
//
//  AthleteViewModelTests.swift
//  CheerCenterTests
//
//  Created by Ian Richardson on 1/21/26.
//

import CoreData
import XCTest

@testable import CheerCenter

/// Tests for AthleteViewModel covering CRUD operations and form state management
@MainActor
final class AthleteViewModelTests: XCTestCase {
    var testContext: NSManagedObjectContext!
    var testStack: SharedTestCoreDataStack!
    var coreDataService: BaseCoreDataService!
    var sut: AthleteViewModel!
    var team: Team!

    override func setUp() {
        super.setUp()
        testStack = SharedTestCoreDataStack.shared
        testContext = testStack.managedObjectContext
        try? testStack.clearAllData()

        // Create test data
        team = testStack.createTestTeam(name: "Test Team")
        _ = testStack.createTestRoutine(team: team)
        try? testContext.save()

        coreDataService = BaseCoreDataService(context: testContext)
        sut = AthleteViewModel(coreDataService: coreDataService)
        sut.setTeam(team)
    }

    override func tearDown() {
        testContext?.reset()
        try? testStack.clearAllData()
        sut = nil
        coreDataService = nil
        team = nil
        testContext = nil
        super.tearDown()
    }

    // MARK: - Initialization Tests

    func test_GivenNewViewModel_WhenInitialized_ThenHasDefaultState() {
        // Then
        XCTAssertFalse(sut.showingAddAthlete)
        XCTAssertEqual(sut.newAthleteName, "")
        XCTAssertFalse(sut.viewState.isLoading)
        XCTAssertNil(sut.viewState.error)
    }

    // MARK: - Form State Tests

    func test_GivenEmptyName_WhenCheckingCanSubmit_ThenReturnsFalse() {
        // Given
        sut.newAthleteName = ""

        // Then
        XCTAssertFalse(sut.canSubmitAthlete)
    }

    func test_GivenWhitespaceOnlyName_WhenCheckingCanSubmit_ThenReturnsFalse() {
        // Given
        sut.newAthleteName = "   "

        // Then
        XCTAssertFalse(sut.canSubmitAthlete)
    }

    func test_GivenValidName_WhenCheckingCanSubmit_ThenReturnsTrue() {
        // Given
        sut.newAthleteName = "Jane Doe"

        // Then
        XCTAssertTrue(sut.canSubmitAthlete)
    }

    func test_GivenNoTeam_WhenCheckingCanSubmit_ThenReturnsFalse() {
        // Given - Create new ViewModel without setting team
        let newViewModel = AthleteViewModel(coreDataService: coreDataService)
        newViewModel.newAthleteName = "Jane Doe"

        // Then
        XCTAssertFalse(newViewModel.canSubmitAthlete)
    }

    // MARK: - Prepare For Add Athlete Tests

    func test_GivenDirtyState_WhenPreparingForAddAthlete_ThenStateIsReset() {
        // Given
        sut.newAthleteName = "Previous Name"
        sut.showingAddAthlete = true

        // When
        sut.prepareForAddAthlete()

        // Then
        XCTAssertEqual(sut.newAthleteName, "")
        XCTAssertFalse(sut.showingAddAthlete)
    }

    // MARK: - Add Athlete Tests

    func test_GivenValidName_WhenAddingAthlete_ThenAthleteIsCreated() async throws {
        // Given
        sut.newAthleteName = "Jane Doe"

        // When
        await sut.addAthlete()

        // Wait a bit for Core Data operations
        try await Task.sleep(nanoseconds: 300_000_000)

        // Then
        XCTAssertEqual(sut.newAthleteName, "", "Name should be cleared after successful add")
        XCTAssertFalse(sut.showingAddAthlete, "Add sheet should be dismissed")

        // Verify athlete was created
        let fetchRequest = NSFetchRequest<Athlete>(entityName: "Athlete")
        fetchRequest.predicate = NSPredicate(format: "name == %@", "Jane Doe")
        let athletes = try testContext.fetch(fetchRequest)
        XCTAssertEqual(athletes.count, 1)
    }

    func test_GivenNoTeamSelected_WhenAddingAthlete_ThenNoAthleteCreated() async throws {
        // Given - Create new ViewModel without team
        let noTeamViewModel = AthleteViewModel(coreDataService: coreDataService)
        noTeamViewModel.newAthleteName = "Jane Doe"

        // When
        await noTeamViewModel.addAthlete()

        // Then - No athlete should be created (no team)
        let fetchRequest = NSFetchRequest<Athlete>(entityName: "Athlete")
        fetchRequest.predicate = NSPredicate(format: "name == %@", "Jane Doe")
        let athletes = try testContext.fetch(fetchRequest)
        XCTAssertEqual(athletes.count, 0)
    }

    // MARK: - Delete Athlete Tests

    func test_GivenExistingAthlete_WhenDeleting_ThenAthleteIsRemoved() async throws {
        // Given
        let athlete = testStack.createTestAthlete(name: "To Be Deleted", team: team)
        try testContext.save()
        let athleteId = athlete.id!

        // When
        await sut.deleteAthlete(athlete)
        try await Task.sleep(nanoseconds: 300_000_000)

        // Then
        let fetchRequest = NSFetchRequest<Athlete>(entityName: "Athlete")
        fetchRequest.predicate = NSPredicate(format: "id == %@", athleteId as CVarArg)
        let athletes = try testContext.fetch(fetchRequest)
        XCTAssertTrue(athletes.isEmpty)
    }

    // MARK: - Set Team Tests

    func test_GivenTeam_WhenSettingTeam_ThenSkillAssignmentServiceIsConfigured() {
        // Given
        let newTeam = testStack.createTestTeam(name: "New Team")
        try? testContext.save()

        // When
        sut.setTeam(newTeam)

        // Then - skillAssignmentService should be configured
        // We can verify by checking that getSkillAssignments works
        let athlete = testStack.createTestAthlete(name: "Test", team: newTeam)
        try? testContext.save()
        let assignments = sut.skillAssignmentService.getSkillAssignments(for: athlete)
        XCTAssertNotNil(assignments)
    }

    // MARK: - Analytics Tests

    func test_GivenShowingAnalyticsIsFalse_WhenSettingToTrue_ThenPropertyIsUpdated() {
        // Given
        XCTAssertFalse(sut.showingAnalytics)

        // When
        sut.showingAnalytics = true

        // Then
        XCTAssertTrue(sut.showingAnalytics)
    }

    func test_GivenNoSelectedAthlete_WhenSettingSelectedAthlete_ThenPropertyIsUpdated() {
        // Given
        let athlete = testStack.createTestAthlete(name: "Test Athlete", team: team)
        try? testContext.save()

        XCTAssertNil(sut.selectedAthleteForAnalytics)

        // When
        sut.selectedAthleteForAnalytics = athlete

        // Then
        XCTAssertEqual(sut.selectedAthleteForAnalytics, athlete)
    }

    // MARK: - Primary Role Tests

    func test_GivenAthleteWithNoSkills_WhenGettingPrimaryRole_ThenReturnsDefaultRole() {
        // Given
        let athlete = testStack.createTestAthlete(name: "New Athlete", team: team)
        try? testContext.save()

        // When
        let role = sut.getPrimaryRole(for: athlete)

        // Then - Should return a default role (implementation-dependent)
        XCTAssertNotNil(role)
    }

    // MARK: - Athlete Skill Assignments Tests

    func test_GivenEmptyAssignments_WhenGettingAthleteSkillAssignments_ThenReturnsEmpty() {
        // When
        let assignments = sut.athleteSkillAssignments

        // Then
        XCTAssertTrue(assignments.isEmpty)
    }

    func test_GivenAssignments_WhenSettingAthleteSkillAssignments_ThenValueIsUpdated() {
        // Given
        let testId = UUID()
        let testAssignment = SkillAssignment(
            skillId: UUID(),
            skillName: "Test Skill",
            sectionName: "Test Section",
            sectionOrder: 1,
            difficulty: "Level Appropriate",
            isSequence: false
        )

        // When
        sut.athleteSkillAssignments = [testId: [testAssignment]]

        // Then
        XCTAssertEqual(sut.athleteSkillAssignments[testId]?.count, 1)
        XCTAssertEqual(sut.athleteSkillAssignments[testId]?.first?.skillName, "Test Skill")
    }

    // MARK: - View State Tests

    func test_GivenLoadingState_WhenCheckingCanSubmit_ThenReturnsFalse() async {
        // Given
        sut.newAthleteName = "Valid Name"
        sut.viewState.isLoading = true

        // Then
        XCTAssertFalse(sut.canSubmitAthlete)
    }

    // MARK: - Integration Tests

    func test_GivenFullWorkflow_WhenAddingAndDeletingAthlete_ThenOperationsSucceed() async throws {
        // Given - Add athlete
        sut.newAthleteName = "Integration Test Athlete"

        // When - Add
        await sut.addAthlete()
        try await Task.sleep(nanoseconds: 300_000_000)

        // Then - Verify added
        let addFetchRequest = NSFetchRequest<Athlete>(entityName: "Athlete")
        addFetchRequest.predicate = NSPredicate(format: "name == %@", "Integration Test Athlete")
        let addedAthletes = try testContext.fetch(addFetchRequest)
        XCTAssertEqual(addedAthletes.count, 1)

        guard let athlete = addedAthletes.first else {
            XCTFail("Athlete should exist")
            return
        }

        // When - Delete
        await sut.deleteAthlete(athlete)
        try await Task.sleep(nanoseconds: 300_000_000)

        // Then - Verify deleted
        let deleteFetchRequest = NSFetchRequest<Athlete>(entityName: "Athlete")
        deleteFetchRequest.predicate = NSPredicate(format: "name == %@", "Integration Test Athlete")
        let deletedAthletes = try testContext.fetch(deleteFetchRequest)
        XCTAssertEqual(deletedAthletes.count, 0)
    }
}
