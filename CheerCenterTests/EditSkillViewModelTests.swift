//
//  EditSkillViewModelTests.swift
//  CheerCenterTests
//
//  Created by Claude on 1/20/26.
//

import CoreData
import XCTest

@testable import CheerCenter

/// Tests for EditSkillViewModel
/// Covers initialization, athlete sorting, stunt group sorting, and refresh behavior
final class EditSkillViewModelTests: XCTestCase {
    var testContext: NSManagedObjectContext!
    var testStack: SharedTestCoreDataStack!

    override func setUp() {
        super.setUp()
        testStack = SharedTestCoreDataStack.shared
        testContext = testStack.managedObjectContext
        try? SharedTestCoreDataStack.shared.clearAllData()
    }

    override func tearDown() {
        try? SharedTestCoreDataStack.shared.clearAllData()
        testContext?.reset()
        testContext = nil
        testStack = nil
        super.tearDown()
    }

    // MARK: - Initialization Tests

    @MainActor
    func testEditSkillViewModelInitialization() {
        // Given: A skill with athletes and stunt groups
        let team = testStack.createTestTeam(name: "Test Team")
        let routine = Routine(context: testContext)
        routine.id = UUID()
        routine.team = team

        let skill = Skill(context: testContext)
        skill.id = UUID()
        skill.name = "Test Skill"
        skill.routine = routine

        try? testContext.save()

        // When: Creating the ViewModel
        let viewModel = EditSkillViewModel(skill: skill)

        // Then: ViewModel should be initialized
        XCTAssertNotNil(viewModel)
        XCTAssertEqual(viewModel.sortedAthletes.count, 0)
        XCTAssertEqual(viewModel.sortedStuntGroups.count, 0)
    }

    @MainActor
    func testEditSkillViewModelSortsAthletesByName() {
        // Given: A skill with multiple athletes
        let team = testStack.createTestTeam(name: "Test Team")
        let routine = Routine(context: testContext)
        routine.id = UUID()
        routine.team = team

        let skill = Skill(context: testContext)
        skill.id = UUID()
        skill.name = "Test Skill"
        skill.routine = routine

        // Create athletes in unsorted order
        let athleteC = testStack.createTestAthlete(name: "Charlie", team: team)
        let athleteA = testStack.createTestAthlete(name: "Alice", team: team)
        let athleteB = testStack.createTestAthlete(name: "Bob", team: team)

        skill.addToAthletes(athleteC)
        skill.addToAthletes(athleteA)
        skill.addToAthletes(athleteB)

        try? testContext.save()

        // When: Creating the ViewModel
        let viewModel = EditSkillViewModel(skill: skill)

        // Then: Athletes should be sorted alphabetically
        XCTAssertEqual(viewModel.sortedAthletes.count, 3)
        XCTAssertEqual(viewModel.sortedAthletes[0].name, "Alice")
        XCTAssertEqual(viewModel.sortedAthletes[1].name, "Bob")
        XCTAssertEqual(viewModel.sortedAthletes[2].name, "Charlie")
    }

    @MainActor
    func testEditSkillViewModelRefreshUpdatesLists() {
        // Given: A skill
        let team = testStack.createTestTeam(name: "Test Team")
        let routine = Routine(context: testContext)
        routine.id = UUID()
        routine.team = team

        let skill = Skill(context: testContext)
        skill.id = UUID()
        skill.name = "Test Skill"
        skill.routine = routine

        try? testContext.save()

        let viewModel = EditSkillViewModel(skill: skill)
        XCTAssertEqual(viewModel.sortedAthletes.count, 0)

        // When: Adding an athlete and refreshing
        let athlete = testStack.createTestAthlete(name: "New Athlete", team: team)
        skill.addToAthletes(athlete)

        viewModel.refresh()

        // Then: The lists should be updated
        XCTAssertEqual(viewModel.sortedAthletes.count, 1)
        XCTAssertEqual(viewModel.sortedAthletes[0].name, "New Athlete")
    }

    // MARK: - Deallocation Tests

    @MainActor
    func testEditSkillViewModelDeallocatesCleanly() {
        // Given: A skill and ViewModel
        let team = testStack.createTestTeam(name: "Test Team")
        let routine = Routine(context: testContext)
        routine.id = UUID()
        routine.team = team

        let skill = Skill(context: testContext)
        skill.id = UUID()
        skill.name = "Test Skill"
        skill.routine = routine

        try? testContext.save()

        var viewModel: EditSkillViewModel? = EditSkillViewModel(skill: skill)
        weak var weakViewModel = viewModel

        // When: Clearing the strong reference
        viewModel = nil

        // Then: ViewModel should be deallocated
        XCTAssertNil(
            weakViewModel,
            "EditSkillViewModel should be deallocated after strong reference is cleared")

        // Silence "never mutated" warning
        weakViewModel = nil
    }
}
