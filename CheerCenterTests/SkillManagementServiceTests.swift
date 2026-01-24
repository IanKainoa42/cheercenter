//
//  SkillManagementServiceTests.swift
//  CheerCenterTests
//
//  Created by Ian Richardson on 1/21/26.
//

import CoreData
import XCTest

@testable import CheerCenter

/// Comprehensive tests for SkillManagementService covering CRUD operations and section management
@MainActor
final class SkillManagementServiceTests: XCTestCase {

    var testContext: NSManagedObjectContext!
    var testStack: SharedTestCoreDataStack!
    var sut: SkillManagementService!
    var team: Team!
    var routine: Routine!

    override func setUp() {
        super.setUp()
        testStack = SharedTestCoreDataStack.shared
        testContext = testStack.managedObjectContext
        try? testStack.clearAllData()

        // Create test data
        team = testStack.createTestTeam(name: "Test Team")
        routine = testStack.createTestRoutine(team: team)
        try? testContext.save()

        sut = SkillManagementService(context: testContext)
    }

    override func tearDown() {
        testContext?.reset()
        try? testStack.clearAllData()
        sut = nil
        team = nil
        routine = nil
        testContext = nil
        super.tearDown()
    }

    // MARK: - Add Skill Tests

    func test_GivenValidData_WhenAddingSkill_ThenSkillIsCreated() {
        // When
        let skill = sut.addSkill(
            to: routine,
            name: "Back Handspring",
            difficulty: "Level Appropriate",
            sectionName: "Standing Tumbling",
            sectionNumber: 1
        )

        // Then
        XCTAssertNotNil(skill)
        XCTAssertEqual(skill?.name, "Back Handspring")
        XCTAssertEqual(skill?.difficulty, "Level Appropriate")
        XCTAssertEqual(skill?.sectionName, "Standing Tumbling")
        XCTAssertEqual(skill?.sectionOrder, 1)
        XCTAssertNotNil(skill?.id)
    }

    func test_GivenSequenceSkill_WhenAddingSkill_ThenSequenceDataIsStored() {
        // When
        let skill = sut.addSkill(
            to: routine,
            name: "Back Tuck Sequence",
            difficulty: "Advanced Level Appropriate",
            sectionName: "Running Tumbling",
            sectionNumber: 2,
            isSequence: true,
            sequenceSkills: "Round Off, Back Handspring, Back Tuck"
        )

        // Then
        XCTAssertNotNil(skill)
        XCTAssertTrue(skill?.isSequence ?? false)
        XCTAssertEqual(skill?.sequenceSkills, "Round Off, Back Handspring, Back Tuck")
    }

    func test_GivenCategoryName_WhenAddingSkill_ThenCategoryIsAssigned() {
        // When
        let skill = sut.addSkill(
            to: routine,
            name: "Extension",
            difficulty: "Level Appropriate",
            sectionName: "Stunts",
            sectionNumber: 3,
            categoryName: "Stunt"
        )

        // Then
        XCTAssertNotNil(skill)
        XCTAssertNotNil(skill?.category)
        XCTAssertEqual(skill?.category?.name, "Stunt")
    }

    func test_GivenMultipleSkills_WhenAddingSkills_ThenAllAreCreated() {
        // When
        let skill1 = sut.addSkill(
            to: routine, name: "Skill 1", difficulty: "Level Appropriate",
            sectionName: "Section 1", sectionNumber: 1)
        let skill2 = sut.addSkill(
            to: routine, name: "Skill 2", difficulty: "Advanced Level Appropriate",
            sectionName: "Section 2", sectionNumber: 2)
        let skill3 = sut.addSkill(
            to: routine, name: "Skill 3", difficulty: "Elite Level Appropriate",
            sectionName: "Section 3", sectionNumber: 3)

        // Then
        XCTAssertNotNil(skill1)
        XCTAssertNotNil(skill2)
        XCTAssertNotNil(skill3)

        let skills = sut.getSkills(for: routine)
        XCTAssertEqual(skills.count, 3)
    }

    // MARK: - Get Skills Tests

    func test_GivenRoutineWithNoSkills_WhenGettingSkills_ThenReturnsEmpty() {
        // When
        let skills = sut.getSkills(for: routine)

        // Then
        XCTAssertTrue(skills.isEmpty)
    }

    func test_GivenRoutineWithSkills_WhenGettingSkills_ThenReturnsAllSkills() {
        // Given
        _ = sut.addSkill(
            to: routine, name: "Skill 1", difficulty: "Level Appropriate",
            sectionName: "Section 1", sectionNumber: 1)
        _ = sut.addSkill(
            to: routine, name: "Skill 2", difficulty: "Level Appropriate",
            sectionName: "Section 2", sectionNumber: 2)

        // When
        let skills = sut.getSkills(for: routine)

        // Then
        XCTAssertEqual(skills.count, 2)
    }

    func test_GivenRoutineWithSkills_WhenGettingSkillsForSection_ThenReturnsOnlyMatchingSkills() {
        // Given
        _ = sut.addSkill(
            to: routine, name: "Tumbling Skill 1", difficulty: "Level Appropriate",
            sectionName: "Tumbling", sectionNumber: 1)
        _ = sut.addSkill(
            to: routine, name: "Tumbling Skill 2", difficulty: "Level Appropriate",
            sectionName: "Tumbling", sectionNumber: 1)
        _ = sut.addSkill(
            to: routine, name: "Stunt Skill", difficulty: "Level Appropriate",
            sectionName: "Stunts", sectionNumber: 2)

        // When
        let tumblingSkills = sut.getSkills(for: "Tumbling", in: routine)
        let stuntSkills = sut.getSkills(for: "Stunts", in: routine)

        // Then
        XCTAssertEqual(tumblingSkills.count, 2)
        XCTAssertEqual(stuntSkills.count, 1)
    }

    func test_GivenRoutineWithSkills_WhenGettingSkillsForNonexistentSection_ThenReturnsEmpty() {
        // Given
        _ = sut.addSkill(
            to: routine, name: "Skill", difficulty: "Level Appropriate",
            sectionName: "Tumbling", sectionNumber: 1)

        // When
        let skills = sut.getSkills(for: "Nonexistent Section", in: routine)

        // Then
        XCTAssertTrue(skills.isEmpty)
    }

    // MARK: - Update Skill Tests

    func test_GivenExistingSkill_WhenUpdatingName_ThenNameIsUpdated() {
        // Given
        guard let skill = sut.addSkill(
            to: routine, name: "Original Name", difficulty: "Level Appropriate",
            sectionName: "Section 1", sectionNumber: 1)
        else {
            XCTFail("Skill should be created")
            return
        }

        // When
        sut.updateSkill(skill, name: "Updated Name")

        // Then
        XCTAssertEqual(skill.name, "Updated Name")
    }

    func test_GivenExistingSkill_WhenUpdatingDifficulty_ThenDifficultyIsUpdated() {
        // Given
        guard let skill = sut.addSkill(
            to: routine, name: "Skill", difficulty: "Level Appropriate",
            sectionName: "Section 1", sectionNumber: 1)
        else {
            XCTFail("Skill should be created")
            return
        }

        // When
        sut.updateSkill(skill, difficulty: "Elite Level Appropriate")

        // Then
        XCTAssertEqual(skill.difficulty, "Elite Level Appropriate")
    }

    func test_GivenExistingSkill_WhenMovingToNewSection_ThenSectionIsUpdated() {
        // Given
        guard let skill = sut.addSkill(
            to: routine, name: "Skill", difficulty: "Level Appropriate",
            sectionName: "Old Section", sectionNumber: 1)
        else {
            XCTFail("Skill should be created")
            return
        }

        // When
        sut.moveSkill(skill, toSection: "New Section")

        // Then
        XCTAssertEqual(skill.sectionName, "New Section")
    }

    func test_GivenExistingSkill_WhenMovingToNewSectionNumber_ThenOrderIsUpdated() {
        // Given
        guard let skill = sut.addSkill(
            to: routine, name: "Skill", difficulty: "Level Appropriate",
            sectionName: "Section", sectionNumber: 1)
        else {
            XCTFail("Skill should be created")
            return
        }

        // When
        sut.moveSkill(skill, toSectionNumber: 5)

        // Then
        XCTAssertEqual(skill.sectionOrder, 5)
    }

    // MARK: - Delete Skill Tests

    func test_GivenExistingSkill_WhenDeleting_ThenSkillIsRemoved() {
        // Given
        guard let skill = sut.addSkill(
            to: routine, name: "To Delete", difficulty: "Level Appropriate",
            sectionName: "Section", sectionNumber: 1)
        else {
            XCTFail("Skill should be created")
            return
        }

        XCTAssertEqual(sut.getSkills(for: routine).count, 1)

        // When
        sut.deleteSkill(skill)

        // Then
        XCTAssertEqual(sut.getSkills(for: routine).count, 0)
    }

    func test_GivenMultipleSkills_WhenDeletingOne_ThenOthersRemain() {
        // Given
        guard let skill1 = sut.addSkill(
            to: routine, name: "Skill 1", difficulty: "Level Appropriate",
            sectionName: "Section", sectionNumber: 1),
            let _ = sut.addSkill(
                to: routine, name: "Skill 2", difficulty: "Level Appropriate",
                sectionName: "Section", sectionNumber: 2)
        else {
            XCTFail("Skills should be created")
            return
        }

        XCTAssertEqual(sut.getSkills(for: routine).count, 2)

        // When
        sut.deleteSkill(skill1)

        // Then
        let remainingSkills = sut.getSkills(for: routine)
        XCTAssertEqual(remainingSkills.count, 1)
        XCTAssertEqual(remainingSkills.first?.name, "Skill 2")
    }

    // MARK: - Section Names Tests

    func test_GivenRoutineWithNoSkills_WhenGettingSectionNames_ThenReturnsEmpty() {
        // When
        let sectionNames = sut.getSectionNames(for: routine)

        // Then
        XCTAssertTrue(sectionNames.isEmpty)
    }

    func test_GivenRoutineWithSkills_WhenGettingSectionNames_ThenReturnsUniqueSections() {
        // Given
        _ = sut.addSkill(
            to: routine, name: "Skill 1", difficulty: "Level Appropriate",
            sectionName: "Tumbling", sectionNumber: 1)
        _ = sut.addSkill(
            to: routine, name: "Skill 2", difficulty: "Level Appropriate",
            sectionName: "Tumbling", sectionNumber: 1)
        _ = sut.addSkill(
            to: routine, name: "Skill 3", difficulty: "Level Appropriate",
            sectionName: "Stunts", sectionNumber: 2)

        // When
        let sectionNames = sut.getSectionNames(for: routine)

        // Then
        XCTAssertEqual(sectionNames.count, 2)
        XCTAssertTrue(sectionNames.contains("Tumbling"))
        XCTAssertTrue(sectionNames.contains("Stunts"))
    }

    // MARK: - Section Statistics Tests

    func test_GivenRoutineWithSkills_WhenGettingStatistics_ThenReturnsCorrectStats() {
        // Given
        _ = sut.addSkill(
            to: routine, name: "Skill 1", difficulty: "Level Appropriate",
            sectionName: "Tumbling", sectionNumber: 1)
        _ = sut.addSkill(
            to: routine, name: "Skill 2", difficulty: "Level Appropriate",
            sectionName: "Tumbling", sectionNumber: 1)
        _ = sut.addSkill(
            to: routine, name: "Skill 3", difficulty: "Level Appropriate",
            sectionName: "Stunts", sectionNumber: 2)

        // When
        let stats = sut.getSectionStatistics(for: routine)

        // Then
        XCTAssertEqual(stats["Tumbling"]?.skillCount, 2)
        XCTAssertEqual(stats["Stunts"]?.skillCount, 1)
    }

    // MARK: - Section Name Availability Tests

    func test_GivenExistingSection_WhenCheckingAvailability_ThenReturnsFalse() {
        // Given
        _ = sut.addSkill(
            to: routine, name: "Skill", difficulty: "Level Appropriate",
            sectionName: "Existing Section", sectionNumber: 1)

        // When
        let isAvailable = sut.isSectionNameAvailable("Existing Section", in: routine)

        // Then
        XCTAssertFalse(isAvailable)
    }

    func test_GivenNoExistingSection_WhenCheckingAvailability_ThenReturnsTrue() {
        // When
        let isAvailable = sut.isSectionNameAvailable("New Section", in: routine)

        // Then
        XCTAssertTrue(isAvailable)
    }

    // MARK: - Next Section Order Tests

    func test_GivenEmptyRoutine_WhenGettingNextOrder_ThenReturnsZero() {
        // When
        let nextOrder = sut.getNextSectionOrder(for: routine)

        // Then
        XCTAssertEqual(nextOrder, 0)
    }

    func test_GivenRoutineWithSkills_WhenGettingNextOrder_ThenReturnsMaxPlusOne() {
        // Given
        _ = sut.addSkill(
            to: routine, name: "Skill 1", difficulty: "Level Appropriate",
            sectionName: "Section 1", sectionNumber: 0)
        _ = sut.addSkill(
            to: routine, name: "Skill 2", difficulty: "Level Appropriate",
            sectionName: "Section 2", sectionNumber: 3)

        // When
        let nextOrder = sut.getNextSectionOrder(for: routine)

        // Then
        XCTAssertEqual(nextOrder, 4)
    }

    // MARK: - Rename Section Tests

    func test_GivenExistingSection_WhenRenaming_ThenAllSkillsAreUpdated() {
        // Given
        _ = sut.addSkill(
            to: routine, name: "Skill 1", difficulty: "Level Appropriate",
            sectionName: "Old Name", sectionNumber: 1)
        _ = sut.addSkill(
            to: routine, name: "Skill 2", difficulty: "Level Appropriate",
            sectionName: "Old Name", sectionNumber: 1)

        // When
        sut.renameSection(from: "Old Name", to: "New Name", in: routine)

        // Then
        let skills = sut.getSkills(for: routine)
        XCTAssertTrue(skills.allSatisfy { $0.sectionName == "New Name" })
    }

    // MARK: - Delete Section Tests

    func test_GivenSectionWithSkills_WhenDeleting_ThenAllSkillsAreRemoved() {
        // Given
        _ = sut.addSkill(
            to: routine, name: "Skill 1", difficulty: "Level Appropriate",
            sectionName: "To Delete", sectionNumber: 1)
        _ = sut.addSkill(
            to: routine, name: "Skill 2", difficulty: "Level Appropriate",
            sectionName: "To Delete", sectionNumber: 1)
        _ = sut.addSkill(
            to: routine, name: "Skill 3", difficulty: "Level Appropriate",
            sectionName: "Keep", sectionNumber: 2)

        XCTAssertEqual(sut.getSkills(for: routine).count, 3)

        // When
        sut.deleteSection(named: "To Delete", in: routine)

        // Then
        let remainingSkills = sut.getSkills(for: routine)
        XCTAssertEqual(remainingSkills.count, 1)
        XCTAssertEqual(remainingSkills.first?.sectionName, "Keep")
    }

    // MARK: - Reorder Sections Tests

    func test_GivenMultipleSections_WhenReordering_ThenOrderIsUpdated() {
        // Given
        _ = sut.addSkill(
            to: routine, name: "Skill 1", difficulty: "Level Appropriate",
            sectionName: "Section A", sectionNumber: 0)
        _ = sut.addSkill(
            to: routine, name: "Skill 2", difficulty: "Level Appropriate",
            sectionName: "Section B", sectionNumber: 1)
        _ = sut.addSkill(
            to: routine, name: "Skill 3", difficulty: "Level Appropriate",
            sectionName: "Section C", sectionNumber: 2)

        // When - Reverse the order
        sut.reorderSections(in: routine, newOrder: ["Section C", "Section B", "Section A"])

        // Then
        let skills = sut.getSkills(for: routine)
        let sectionCSkill = skills.first { $0.sectionName == "Section C" }
        let sectionBSkill = skills.first { $0.sectionName == "Section B" }
        let sectionASkill = skills.first { $0.sectionName == "Section A" }

        XCTAssertEqual(sectionCSkill?.sectionOrder, 0)
        XCTAssertEqual(sectionBSkill?.sectionOrder, 1)
        XCTAssertEqual(sectionASkill?.sectionOrder, 2)
    }

    // MARK: - Common Sections Tests

    func test_CommonSections_ContainsExpectedSections() {
        // Then
        let commonSections = SkillManagementService.commonSections

        XCTAssertTrue(commonSections.contains("Opening"))
        XCTAssertTrue(commonSections.contains("Standing Tumbling 1"))
        XCTAssertTrue(commonSections.contains("Running Tumbling 1"))
        XCTAssertTrue(commonSections.contains("Stunts"))
        XCTAssertTrue(commonSections.contains("Pyramid 1"))
        XCTAssertTrue(commonSections.contains("Jumps"))
        XCTAssertTrue(commonSections.contains("Dance"))
    }

    // MARK: - Stunt Group Tests

    func test_GivenTeam_WhenGettingStuntGroups_ThenReturnsTeamGroups() {
        // Given
        let stuntGroup = testStack.createTestStuntGroup(name: "Group 1", team: team)
        try? testContext.save()

        // When
        let groups = sut.getStuntGroups(for: team)

        // Then
        XCTAssertEqual(groups.count, 1)
        XCTAssertEqual(groups.first?.name, stuntGroup.name)
    }

    func test_GivenNoStuntGroups_WhenGettingAvailableGroups_ThenReturnsEmpty() {
        // When
        let availableGroups = sut.getAvailableStuntGroups(for: team)

        // Then
        XCTAssertTrue(availableGroups.isEmpty)
    }

    // MARK: - Integration Tests

    func test_FullWorkflow_CreateUpdateDeleteSkill() {
        // Given - Create
        guard let skill = sut.addSkill(
            to: routine, name: "Original", difficulty: "Level Appropriate",
            sectionName: "Section", sectionNumber: 1)
        else {
            XCTFail("Skill should be created")
            return
        }

        XCTAssertEqual(sut.getSkills(for: routine).count, 1)

        // When - Update
        sut.updateSkill(skill, name: "Updated", difficulty: "Elite Level Appropriate")

        // Then - Verify update
        XCTAssertEqual(skill.name, "Updated")
        XCTAssertEqual(skill.difficulty, "Elite Level Appropriate")

        // When - Delete
        sut.deleteSkill(skill)

        // Then - Verify deletion
        XCTAssertEqual(sut.getSkills(for: routine).count, 0)
    }

    func test_MultipleRoutines_SkillsAreIsolated() {
        // Given - Two teams with separate routines
        let team2 = testStack.createTestTeam(name: "Team 2")
        let routine2 = testStack.createTestRoutine(team: team2)
        try? testContext.save()

        // When - Add skills to each routine
        _ = sut.addSkill(
            to: routine, name: "Skill for Routine 1", difficulty: "Level Appropriate",
            sectionName: "Section", sectionNumber: 1)
        _ = sut.addSkill(
            to: routine2, name: "Skill for Routine 2", difficulty: "Level Appropriate",
            sectionName: "Section", sectionNumber: 1)

        // Then - Each routine has only its own skill
        let routine1Skills = sut.getSkills(for: routine)
        let routine2Skills = sut.getSkills(for: routine2)

        XCTAssertEqual(routine1Skills.count, 1)
        XCTAssertEqual(routine2Skills.count, 1)
        XCTAssertEqual(routine1Skills.first?.name, "Skill for Routine 1")
        XCTAssertEqual(routine2Skills.first?.name, "Skill for Routine 2")
    }
}
