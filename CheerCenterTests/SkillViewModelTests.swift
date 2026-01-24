//
//  SkillViewModelTests.swift
//  CheerCenterTests
//
//  Created by Ian Richardson on 1/21/26.
//

import CoreData
import XCTest

@testable import CheerCenter

/// Tests for SkillViewModel covering skill CRUD operations and classification logic
@MainActor
final class SkillViewModelTests: XCTestCase {

    var testContext: NSManagedObjectContext!
    var testStack: SharedTestCoreDataStack!
    var coreDataService: BaseCoreDataService!
    var sut: SkillViewModel!
    var team: Team!
    var routine: Routine!
    var section: Section!

    override func setUp() {
        super.setUp()
        testStack = SharedTestCoreDataStack.shared
        testContext = testStack.managedObjectContext
        try? testStack.clearAllData()

        // Create test data
        team = testStack.createTestTeam(name: "Test Team")
        routine = testStack.createTestRoutine(team: team)
        section = testStack.createTestSection(name: "Test Section", routine: routine, order: 1)
        try? testContext.save()

        coreDataService = BaseCoreDataService(context: testContext)
        sut = SkillViewModel(coreDataService: coreDataService)
    }

    override func tearDown() {
        testContext?.reset()
        try? testStack.clearAllData()
        sut = nil
        coreDataService = nil
        team = nil
        routine = nil
        section = nil
        testContext = nil
        super.tearDown()
    }

    // MARK: - Initialization Tests

    func test_GivenNewViewModel_WhenInitialized_ThenHasDefaultState() {
        // Then
        XCTAssertFalse(sut.viewState.isLoading)
        XCTAssertNil(sut.viewState.error)
        XCTAssertNotNil(sut.context)
    }

    func test_GivenNewViewModel_WhenAccessingContext_ThenReturnsServiceContext() {
        // Then
        XCTAssertEqual(sut.context, testContext)
    }

    // MARK: - Difficulty Levels Tests

    func test_DifficultyLevels_ContainsExpectedValues() {
        // Then
        let levels = SkillViewModel.difficultyLevels

        XCTAssertEqual(levels.count, 3)
        XCTAssertTrue(levels.contains("Level Appropriate"))
        XCTAssertTrue(levels.contains("Advanced Level Appropriate"))
        XCTAssertTrue(levels.contains("Elite Level Appropriate"))
    }

    // MARK: - Create Entity Tests

    func test_GivenValidEntityName_WhenCreatingEntity_ThenEntityIsCreated() throws {
        // When
        let skill: Skill = try sut.createEntity(
            entityName: "Skill",
            context: testContext
        ) { skill in
            skill.id = UUID()
            skill.name = "Test Skill"
            skill.difficulty = "Level Appropriate"
        }

        // Then
        XCTAssertNotNil(skill)
        XCTAssertEqual(skill.name, "Test Skill")
        XCTAssertEqual(skill.difficulty, "Level Appropriate")
    }

    func test_GivenInvalidEntityName_WhenCreatingEntity_ThenThrowsError() {
        // When/Then
        XCTAssertThrowsError(
            try sut.createEntity(
                entityName: "NonexistentEntity",
                context: testContext
            ) { (_: Skill) in }
        ) { error in
            XCTAssertTrue(error is SkillError)
        }
    }

    // MARK: - Add Skill Tests

    func test_GivenValidData_WhenAddingSkill_ThenNoErrorIsSet() async {
        // When
        sut.addSkill(
            to: section,
            name: "Back Handspring",
            difficulty: "Level Appropriate",
            context: testContext
        )

        // Wait for async operation
        try? await Task.sleep(nanoseconds: 300_000_000)

        // Then
        XCTAssertNil(sut.viewState.error)
    }

    func test_GivenEmptyName_WhenAddingSkill_ThenErrorIsSet() async {
        // When
        sut.addSkill(
            to: section,
            name: "",
            difficulty: "Level Appropriate",
            context: testContext
        )

        // Wait for sync validation
        try? await Task.sleep(nanoseconds: 100_000_000)

        // Then
        XCTAssertNotNil(sut.viewState.error)
    }

    // MARK: - Add Skill Sequence Tests

    func test_GivenValidSequence_WhenAddingSkillSequence_ThenNoErrorIsSet() async {
        // When
        sut.addSkillSequence(
            to: section,
            name: "Tumbling Pass",
            difficulty: "Advanced Level Appropriate",
            sequenceSkills: "Round Off, Back Handspring, Back Tuck",
            context: testContext
        )

        // Wait for async operation
        try? await Task.sleep(nanoseconds: 300_000_000)

        // Then
        XCTAssertNil(sut.viewState.error)
    }

    func test_GivenEmptySequenceSkills_WhenAddingSkillSequence_ThenErrorIsSet() async {
        // When
        sut.addSkillSequence(
            to: section,
            name: "Tumbling Pass",
            difficulty: "Level Appropriate",
            sequenceSkills: "",
            context: testContext
        )

        // Wait for sync validation
        try? await Task.sleep(nanoseconds: 100_000_000)

        // Then
        XCTAssertNotNil(sut.viewState.error)
    }

    // MARK: - Skill Classification Tests - Category Based

    func test_GivenStuntCategorySkill_WhenCheckingIsStuntByCategory_ThenReturnsTrue() throws {
        // Given
        let stuntCategory = SkillCategory(context: testContext)
        stuntCategory.id = UUID()
        stuntCategory.name = "Stunt"

        let skill = testStack.createTestSkill(name: "Extension", routine: routine, sectionOrder: 1)
        skill.category = stuntCategory
        try testContext.save()

        // When
        let isStunt = sut.isStuntSkillByCategory(skill)

        // Then
        XCTAssertTrue(isStunt)
    }

    func test_GivenTossCategorySkill_WhenCheckingIsTossByCategory_ThenReturnsTrue() throws {
        // Given
        let tossCategory = SkillCategory(context: testContext)
        tossCategory.id = UUID()
        tossCategory.name = "Toss"

        let skill = testStack.createTestSkill(name: "Basket Toss", routine: routine, sectionOrder: 1)
        skill.category = tossCategory
        try testContext.save()

        // When
        let isToss = sut.isTossSkillByCategory(skill)

        // Then
        XCTAssertTrue(isToss)
    }

    func test_GivenNonStuntCategory_WhenCheckingIsStuntByCategory_ThenReturnsFalse() throws {
        // Given
        let tumblingCategory = SkillCategory(context: testContext)
        tumblingCategory.id = UUID()
        tumblingCategory.name = "Tumbling"

        let skill = testStack.createTestSkill(name: "Back Handspring", routine: routine, sectionOrder: 1)
        skill.category = tumblingCategory
        try testContext.save()

        // When
        let isStunt = sut.isStuntSkillByCategory(skill)

        // Then
        XCTAssertFalse(isStunt)
    }

    func test_GivenNoCategory_WhenCheckingIsStuntByCategory_ThenReturnsFalse() {
        // Given
        let skill = testStack.createTestSkill(name: "Skill", routine: routine, sectionOrder: 1)
        // No category set

        // When
        let isStunt = sut.isStuntSkillByCategory(skill)

        // Then
        XCTAssertFalse(isStunt)
    }

    // MARK: - Is Stunt Or Toss Skill Tests

    func test_GivenSkillInStuntSection_WhenCheckingIsStuntOrToss_ThenReturnsTrue() {
        // Given
        let skill = testStack.createTestSkill(name: "Custom Skill", routine: routine, sectionOrder: 1)
        skill.sectionName = "Stunt Section"

        // When
        let isStuntOrToss = sut.isStuntOrTossSkill(skill)

        // Then
        XCTAssertTrue(isStuntOrToss)
    }

    func test_GivenSkillInPyramidSection_WhenCheckingIsStuntOrToss_ThenReturnsTrue() {
        // Given
        let skill = testStack.createTestSkill(name: "Pyramid Skill", routine: routine, sectionOrder: 1)
        skill.sectionName = "Pyramid 1"

        // When
        let isStuntOrToss = sut.isStuntOrTossSkill(skill)

        // Then
        XCTAssertTrue(isStuntOrToss)
    }

    func test_GivenSkillInTossSection_WhenCheckingIsStuntOrToss_ThenReturnsTrue() {
        // Given
        let skill = testStack.createTestSkill(name: "Toss Skill", routine: routine, sectionOrder: 1)
        skill.sectionName = "Tosses"

        // When
        let isStuntOrToss = sut.isStuntOrTossSkill(skill)

        // Then
        XCTAssertTrue(isStuntOrToss)
    }

    func test_GivenJumpSkillName_WhenCheckingIsStuntOrToss_ThenReturnsFalse() {
        // Given - Jump skills should not be classified as stunts
        let skill = testStack.createTestSkill(name: "Toe Touch", routine: routine, sectionOrder: 1)
        skill.sectionName = "Jumps"

        // When
        let isStuntOrToss = sut.isStuntOrTossSkill(skill)

        // Then
        XCTAssertFalse(isStuntOrToss)
    }

    func test_GivenTumblingSkillName_WhenCheckingIsStuntOrToss_ThenReturnsFalse() {
        // Given - Tumbling skills should not be classified as stunts
        let skill = testStack.createTestSkill(name: "Back Handspring", routine: routine, sectionOrder: 1)
        skill.sectionName = "Standing Tumbling"

        // When
        let isStuntOrToss = sut.isStuntOrTossSkill(skill)

        // Then
        XCTAssertFalse(isStuntOrToss)
    }

    // MARK: - Sequence Skills Count Tests

    func test_GivenNonSequenceSkill_WhenGettingSequenceCounts_ThenReturnsEmpty() {
        // Given
        let skill = testStack.createTestSkill(name: "Single Skill", routine: routine, sectionOrder: 1)
        skill.isSequence = false

        // When
        let counts = sut.getSequenceSkillCounts(for: skill)

        // Then
        XCTAssertTrue(counts.isEmpty)
    }

    func test_GivenSequenceSkill_WhenGettingSequenceCounts_ThenReturnsParsedCounts() {
        // Given
        let skill = testStack.createTestSkill(name: "Tumbling Pass", routine: routine, sectionOrder: 1)
        skill.isSequence = true
        skill.sequenceSkills = "Round Off, Back Handspring, Back Tuck"

        // When
        let counts = sut.getSequenceSkillCounts(for: skill)

        // Then
        XCTAssertEqual(counts["Round Off"], 1)
        XCTAssertEqual(counts["Back Handspring"], 1)
        XCTAssertEqual(counts["Back Tuck"], 1)
    }

    func test_GivenSequenceWithDuplicates_WhenGettingSequenceCounts_ThenCountsDuplicates() {
        // Given
        let skill = testStack.createTestSkill(name: "Tumbling Pass", routine: routine, sectionOrder: 1)
        skill.isSequence = true
        skill.sequenceSkills = "Back Handspring, Back Handspring, Back Tuck"

        // When
        let counts = sut.getSequenceSkillCounts(for: skill)

        // Then
        XCTAssertEqual(counts["Back Handspring"], 2)
        XCTAssertEqual(counts["Back Tuck"], 1)
    }

    // MARK: - Skill Instances Tests

    func test_GivenSkillWithNoAthletes_WhenGettingInstances_ThenReturnsZero() {
        // Given
        let skill = testStack.createTestSkill(name: "Skill", routine: routine, sectionOrder: 1)

        // When
        let instances = sut.getSkillInstances(for: skill)

        // Then
        XCTAssertEqual(instances, 0)
    }

    func test_GivenSkillWithAthletes_WhenGettingInstances_ThenReturnsCount() throws {
        // Given
        let skill = testStack.createTestSkill(name: "Skill", routine: routine, sectionOrder: 1)
        let athlete1 = testStack.createTestAthlete(name: "Athlete 1", team: team)
        let athlete2 = testStack.createTestAthlete(name: "Athlete 2", team: team)
        skill.addToAthletes(athlete1)
        skill.addToAthletes(athlete2)
        try testContext.save()

        // When
        let instances = sut.getSkillInstances(for: skill)

        // Then
        XCTAssertEqual(instances, 2)
    }

    func test_GivenMultipleSkills_WhenGettingTotalInstances_ThenReturnsSumOfAthletes() throws {
        // Given
        let skill1 = testStack.createTestSkill(name: "Skill 1", routine: routine, sectionOrder: 1)
        let skill2 = testStack.createTestSkill(name: "Skill 2", routine: routine, sectionOrder: 2)
        let athlete1 = testStack.createTestAthlete(name: "Athlete 1", team: team)
        let athlete2 = testStack.createTestAthlete(name: "Athlete 2", team: team)
        let athlete3 = testStack.createTestAthlete(name: "Athlete 3", team: team)

        skill1.addToAthletes(athlete1)
        skill1.addToAthletes(athlete2)
        skill2.addToAthletes(athlete3)
        try testContext.save()

        // When
        let totalInstances = sut.getTotalSkillInstances(for: [skill1, skill2])

        // Then
        XCTAssertEqual(totalInstances, 3)
    }

    // MARK: - Category Management Tests

    func test_GivenCategoryWithSkills_WhenGettingSkillsForCategory_ThenReturnsMatchingSkills() throws {
        // Given
        let category = SkillCategory(context: testContext)
        category.id = UUID()
        category.name = "Stunt"

        let skill1 = testStack.createTestSkill(name: "Extension", routine: routine, sectionOrder: 1)
        skill1.category = category

        let skill2 = testStack.createTestSkill(name: "Liberty", routine: routine, sectionOrder: 2)
        skill2.category = category

        try testContext.save()

        // When
        let skills = sut.getSkillsForCategory(category)

        // Then
        XCTAssertEqual(skills.count, 2)
    }

    func test_GivenRoutineWithCategories_WhenGettingCategoriesForRoutine_ThenReturnsCategories() throws {
        // Given
        let category1 = SkillCategory(context: testContext)
        category1.id = UUID()
        category1.name = "Category 1"

        let category2 = SkillCategory(context: testContext)
        category2.id = UUID()
        category2.name = "Category 2"

        routine.addToCategories(category1)
        routine.addToCategories(category2)
        try testContext.save()

        // When
        let categories = sut.getCategoriesForRoutine(routine)

        // Then
        XCTAssertEqual(categories.count, 2)
    }

    // MARK: - Update Skill Tests

    func test_GivenExistingSkill_WhenUpdating_ThenNoImmediateError() async {
        // Given
        let skill = testStack.createTestSkill(name: "Original", routine: routine, sectionOrder: 1)
        try? testContext.save()

        // When
        sut.updateSkill(skill, name: "Updated", difficulty: "Advanced Level Appropriate", context: testContext)

        // Wait for async operation
        try? await Task.sleep(nanoseconds: 300_000_000)

        // Then
        XCTAssertNil(sut.viewState.error)
    }

    func test_GivenExistingSkill_WhenUpdatingWithEmptyName_ThenErrorIsSet() async {
        // Given
        let skill = testStack.createTestSkill(name: "Original", routine: routine, sectionOrder: 1)
        try? testContext.save()

        // When
        sut.updateSkill(skill, name: "", difficulty: "Level Appropriate", context: testContext)

        // Wait for sync validation
        try? await Task.sleep(nanoseconds: 100_000_000)

        // Then
        XCTAssertNotNil(sut.viewState.error)
    }

    // MARK: - Section Categories Tests

    func test_GivenSectionWithCategories_WhenGettingCategoriesForSection_ThenReturnsCategories() throws {
        // Given
        let category = SkillCategory(context: testContext)
        category.id = UUID()
        category.name = "Section Category"

        section.addToCategories(category)
        try testContext.save()

        // When
        let categories = sut.getCategoriesForSection(section)

        // Then
        XCTAssertEqual(categories.count, 1)
        XCTAssertEqual(categories.first?.name, "Section Category")
    }

    func test_GivenSectionWithNoCategories_WhenGettingCategoriesForSection_ThenReturnsEmpty() {
        // When
        let categories = sut.getCategoriesForSection(section)

        // Then
        XCTAssertTrue(categories.isEmpty)
    }

    // MARK: - Replace Skill Tests

    func test_GivenExistingSkill_WhenReplacingWithOfficialSkill_ThenNoImmediateError() async {
        // Given
        let skill = testStack.createTestSkill(name: "Original", routine: routine, sectionOrder: 1)
        try? testContext.save()

        let officialSkill: [String: Any] = [
            "name": "Official Skill Name",
            "difficulty": "Elite Level Appropriate",
            "isSequence": true,
            "sequenceSkills": "Skill A, Skill B",
            "category": "Stunt"
        ]

        // When
        sut.replaceSkill(skill, with: officialSkill, context: testContext)

        // Wait for async operation
        try? await Task.sleep(nanoseconds: 300_000_000)

        // Then
        XCTAssertNil(sut.viewState.error)
    }
}
