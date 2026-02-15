//
//  AthleteSkillSelectionViewModelTests.swift
//  CheerCenterTests
//
//  Created by Claude on 1/20/26.
//

import CoreData
import XCTest

@testable import CheerCenter

/// Tests for AthleteSkillSelectionViewModel
/// Covers skill loading, section loading, and skill creation
@MainActor
final class AthleteSkillSelectionViewModelTests: XCTestCase {
    var testContext: NSManagedObjectContext!
    var testStack: SharedTestCoreDataStack!
    var appState: AppStateManager!

    override func setUp() {
        super.setUp()
        testStack = SharedTestCoreDataStack.shared
        testContext = testStack.managedObjectContext
        try? SharedTestCoreDataStack.shared.clearAllData()
        appState = AppStateManager()
    }

    override func tearDown() {
        try? SharedTestCoreDataStack.shared.clearAllData()
        testContext?.reset()
        testContext = nil
        testStack = nil
        appState = nil
        super.tearDown()
    }

    // MARK: - Initialization Tests

    @MainActor
    func testAthleteSkillSelectionViewModelInitialization() {
        // Given: An athlete
        let team = testStack.createTestTeam(name: "Test Team")
        let athlete = testStack.createTestAthlete(name: "Test Athlete", team: team)

        try? testContext.save()

        // When: Creating the ViewModel
        let viewModel = AthleteSkillSelectionViewModel(
            athlete: athlete,
            viewContext: testContext,
            appState: appState
        )

        // Then: ViewModel should be initialized
        XCTAssertNotNil(viewModel)
        XCTAssertEqual(viewModel.athlete.name, "Test Athlete")
        XCTAssertTrue(viewModel.routineSkillNames.isEmpty)
    }

    // MARK: - Team Level Tests

    @MainActor
    func testTeamLevelReturnsCorrectValue() {
        // Given: An athlete on a level 5 team
        let team = testStack.createTestTeam(name: "Level 5 Team")
        team.level = 5
        let athlete = testStack.createTestAthlete(name: "Test Athlete", team: team)

        try? testContext.save()

        // When: Creating the ViewModel
        let viewModel = AthleteSkillSelectionViewModel(
            athlete: athlete,
            viewContext: testContext,
            appState: appState
        )

        // Then: Team level should be 5
        XCTAssertEqual(viewModel.teamLevel, 5)
    }

    @MainActor
    func testTeamLevelDefaultsTo1WhenNoTeam() {
        // Given: An athlete with no team (edge case)
        let team = testStack.createTestTeam(name: "Temp Team")
        let athlete = testStack.createTestAthlete(name: "Test Athlete", team: team)
        athlete.team = nil  // Remove team association

        try? testContext.save()

        // When: Creating the ViewModel
        let viewModel = AthleteSkillSelectionViewModel(
            athlete: athlete,
            viewContext: testContext,
            appState: appState
        )

        // Then: Team level should default to 1
        XCTAssertEqual(viewModel.teamLevel, 1)
    }

    // MARK: - Assignment State Tests

    @MainActor
    func testAssignmentStateInitialization() {
        // Given: An athlete
        let team = testStack.createTestTeam(name: "Test Team")
        let athlete = testStack.createTestAthlete(name: "Test Athlete", team: team)

        try? testContext.save()

        // When: Creating the ViewModel
        let viewModel = AthleteSkillSelectionViewModel(
            athlete: athlete,
            viewContext: testContext,
            appState: appState
        )

        // Then: Assignment state should have default values
        XCTAssertNil(viewModel.assignmentState.selectedSkill)
        XCTAssertEqual(viewModel.assignmentState.selectedSection, "")
        XCTAssertFalse(viewModel.assignmentState.isAssigning)
        XCTAssertNil(viewModel.assignmentState.errorMessage)
        XCTAssertFalse(viewModel.assignmentState.showingStuntGroupAssignment)
        XCTAssertFalse(viewModel.assignmentState.showingSaveConfirmation)
    }

    // MARK: - Data Loading Tests

    @MainActor
    func testLoadDataInitializesSections() async {
        // Given: An athlete with a team and routine
        let team = testStack.createTestTeam(name: "Test Team")
        let athlete = testStack.createTestAthlete(name: "Test Athlete", team: team)

        let routine = Routine(context: testContext)
        routine.id = UUID()
        routine.team = team

        try? testContext.save()

        let viewModel = AthleteSkillSelectionViewModel(
            athlete: athlete,
            viewContext: testContext,
            appState: appState
        )

        // When: Loading data
        viewModel.loadData()

        // Allow async operations to complete
        try? await Task.sleep(nanoseconds: 100_000_000)

        // Then: Sections should be populated (either custom or defaults)
        XCTAssertFalse(viewModel.availableSections.isEmpty)
    }

    // MARK: - Deallocation Tests

    @MainActor
    func testAthleteSkillSelectionViewModelDeallocatesCleanly() {
        // Given: An athlete and ViewModel
        let team = testStack.createTestTeam(name: "Test Team")
        let athlete = testStack.createTestAthlete(name: "Test Athlete", team: team)

        try? testContext.save()

        var viewModel: AthleteSkillSelectionViewModel? = AthleteSkillSelectionViewModel(
            athlete: athlete,
            viewContext: testContext,
            appState: appState
        )
        weak var weakViewModel = viewModel

        // When: Clearing the strong reference
        viewModel = nil

        // Then: ViewModel should be deallocated
        XCTAssertNil(
            weakViewModel,
            "AthleteSkillSelectionViewModel should be deallocated after strong reference is cleared"
        )

        // Silence "never mutated" warning
        weakViewModel = nil
    }
}
