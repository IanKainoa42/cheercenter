//
//  SkillCategoryServiceTests.swift
//  CheerCenterTests
//
//  Created by Ian Richardson on 1/21/26.
//

import CoreData
import XCTest

@testable import CheerCenter

/// Tests for SkillCategoryService covering category operations
/// Note: SkillCategoryService is a singleton that uses PersistenceController.shared
/// These tests verify the public API works correctly with Core Data entities
@MainActor
final class SkillCategoryServiceTests: XCTestCase {

    var testContext: NSManagedObjectContext!
    var testStack: SharedTestCoreDataStack!
    var factory: MockDataFactory!
    var team: Team!
    var routine: Routine!

    override func setUp() {
        super.setUp()
        testStack = SharedTestCoreDataStack.shared
        testContext = testStack.managedObjectContext
        factory = MockDataFactory(context: testContext)
        try? testStack.clearAllData()

        // Create test data
        team = testStack.createTestTeam(name: "Test Team")
        routine = testStack.createTestRoutine(team: team)
        try? testContext.save()
    }

    override func tearDown() {
        testContext?.reset()
        try? testStack.clearAllData()
        team = nil
        routine = nil
        factory = nil
        testContext = nil
        super.tearDown()
    }

    // MARK: - Category Creation Helper

    private func createCategory(name: String, displayOrder: Int16 = 0, isMain: Bool = false) -> SkillCategory {
        let category = SkillCategory(context: testContext)
        category.id = UUID()
        category.name = name
        category.displayOrder = displayOrder
        category.isMainCategory = isMain
        return category
    }

    // MARK: - Get Categories For Routine Tests

    func test_GivenRoutineWithNoCategories_WhenGettingCategories_ThenReturnsEmpty() {
        // Given - routine has no categories

        // When
        let sut = SkillCategoryService.shared
        let categories = sut.getCategoriesForRoutine(routine)

        // Then
        XCTAssertTrue(categories.isEmpty)
    }

    func test_GivenRoutineWithCategories_WhenGettingCategories_ThenReturnsCategories() throws {
        // Given
        let stuntCategory = createCategory(name: "Stunt", displayOrder: 1)
        let tumblingCategory = createCategory(name: "Tumbling", displayOrder: 2)
        routine.addToCategories(stuntCategory)
        routine.addToCategories(tumblingCategory)
        try testContext.save()

        // When
        let sut = SkillCategoryService.shared
        let categories = sut.getCategoriesForRoutine(routine)

        // Then
        XCTAssertEqual(categories.count, 2)
        let categoryNames = categories.compactMap { $0.name }
        XCTAssertTrue(categoryNames.contains("Stunt"))
        XCTAssertTrue(categoryNames.contains("Tumbling"))
    }

    // MARK: - Add Category To Routine Tests

    func test_GivenCategory_WhenAddingToRoutine_ThenCategoryIsAdded() throws {
        // Given
        let category = createCategory(name: "New Category")
        try testContext.save()

        // When
        let sut = SkillCategoryService.shared
        sut.addCategoryToRoutine(category, routine: routine)
        try testContext.save()

        // Then
        let categories = sut.getCategoriesForRoutine(routine)
        XCTAssertEqual(categories.count, 1)
        XCTAssertEqual(categories.first?.name, "New Category")
    }

    func test_GivenMultipleCategories_WhenAddingToRoutine_ThenAllAreAdded() throws {
        // Given
        let category1 = createCategory(name: "Category 1", displayOrder: 1)
        let category2 = createCategory(name: "Category 2", displayOrder: 2)
        let category3 = createCategory(name: "Category 3", displayOrder: 3)
        try testContext.save()

        // When
        let sut = SkillCategoryService.shared
        sut.addCategoryToRoutine(category1, routine: routine)
        sut.addCategoryToRoutine(category2, routine: routine)
        sut.addCategoryToRoutine(category3, routine: routine)
        try testContext.save()

        // Then
        let categories = sut.getCategoriesForRoutine(routine)
        XCTAssertEqual(categories.count, 3)
    }

    // MARK: - Remove Category From Routine Tests

    func test_GivenRoutineWithCategory_WhenRemovingCategory_ThenCategoryIsRemoved() throws {
        // Given
        let category = createCategory(name: "To Remove")
        routine.addToCategories(category)
        try testContext.save()

        XCTAssertEqual(SkillCategoryService.shared.getCategoriesForRoutine(routine).count, 1)

        // When
        let sut = SkillCategoryService.shared
        sut.removeCategoryFromRoutine(category, routine: routine)
        try testContext.save()

        // Then
        let categories = sut.getCategoriesForRoutine(routine)
        XCTAssertTrue(categories.isEmpty)
    }

    func test_GivenRoutineWithMultipleCategories_WhenRemovingOne_ThenOthersRemain() throws {
        // Given
        let category1 = createCategory(name: "Keep 1", displayOrder: 1)
        let category2 = createCategory(name: "Remove", displayOrder: 2)
        let category3 = createCategory(name: "Keep 2", displayOrder: 3)
        routine.addToCategories(category1)
        routine.addToCategories(category2)
        routine.addToCategories(category3)
        try testContext.save()

        // When
        let sut = SkillCategoryService.shared
        sut.removeCategoryFromRoutine(category2, routine: routine)
        try testContext.save()

        // Then
        let categories = sut.getCategoriesForRoutine(routine)
        XCTAssertEqual(categories.count, 2)
        let categoryNames = categories.compactMap { $0.name }
        XCTAssertTrue(categoryNames.contains("Keep 1"))
        XCTAssertTrue(categoryNames.contains("Keep 2"))
        XCTAssertFalse(categoryNames.contains("Remove"))
    }

    // MARK: - Get Skills For Category Tests

    func test_GivenCategoryWithNoSkills_WhenGettingSkills_ThenReturnsEmpty() throws {
        // Given
        let category = createCategory(name: "Empty Category")
        try testContext.save()

        // When
        let sut = SkillCategoryService.shared
        let skills = sut.getSkillsForCategory(category, in: routine)

        // Then
        XCTAssertTrue(skills.isEmpty)
    }

    func test_GivenCategoryWithSkills_WhenGettingSkills_ThenReturnsMatchingSkills() throws {
        // Given
        let stuntCategory = createCategory(name: "Stunt")
        let tumblingCategory = createCategory(name: "Tumbling")

        let stuntSkill = testStack.createTestSkill(name: "Extension", routine: routine, sectionOrder: 1)
        stuntSkill.category = stuntCategory

        let tumblingSkill = testStack.createTestSkill(name: "Back Handspring", routine: routine, sectionOrder: 2)
        tumblingSkill.category = tumblingCategory

        try testContext.save()

        // When
        let sut = SkillCategoryService.shared
        let stuntSkills = sut.getSkillsForCategory(stuntCategory, in: routine)

        // Then
        XCTAssertEqual(stuntSkills.count, 1)
        XCTAssertEqual(stuntSkills.first?.name, "Extension")
    }

    func test_GivenCategoryWithMultipleSkills_WhenGettingSkills_ThenReturnsAllMatchingSkills() throws {
        // Given
        let category = createCategory(name: "Stunt")

        let skill1 = testStack.createTestSkill(name: "Extension", routine: routine, sectionOrder: 1)
        skill1.category = category

        let skill2 = testStack.createTestSkill(name: "Liberty", routine: routine, sectionOrder: 2)
        skill2.category = category

        let skill3 = testStack.createTestSkill(name: "Heel Stretch", routine: routine, sectionOrder: 3)
        skill3.category = category

        try testContext.save()

        // When
        let sut = SkillCategoryService.shared
        let skills = sut.getSkillsForCategory(category, in: routine)

        // Then
        XCTAssertEqual(skills.count, 3)
        let skillNames = skills.compactMap { $0.name }
        XCTAssertTrue(skillNames.contains("Extension"))
        XCTAssertTrue(skillNames.contains("Liberty"))
        XCTAssertTrue(skillNames.contains("Heel Stretch"))
    }

    // MARK: - Edge Cases

    func test_GivenNilCategoriesRelationship_WhenGettingCategories_ThenReturnsEmpty() {
        // Given - Fresh routine with nil categories (default state)
        let newRoutine = testStack.createTestRoutine(team: team)

        // When
        let sut = SkillCategoryService.shared
        let categories = sut.getCategoriesForRoutine(newRoutine)

        // Then
        XCTAssertTrue(categories.isEmpty)
    }

    func test_GivenCategoryWithMixedSkills_WhenGettingSkillsForRoutine_ThenFiltersCorrectly() throws {
        // Given - Create two routines
        let team2 = testStack.createTestTeam(name: "Team 2")
        let routine2 = testStack.createTestRoutine(team: team2)

        let category = createCategory(name: "Stunt")

        // Skill in routine 1
        let skill1 = testStack.createTestSkill(name: "Skill for Routine 1", routine: routine, sectionOrder: 1)
        skill1.category = category

        // Skill in routine 2
        let skill2 = testStack.createTestSkill(name: "Skill for Routine 2", routine: routine2, sectionOrder: 1)
        skill2.category = category

        try testContext.save()

        // When
        let sut = SkillCategoryService.shared
        let routine1Skills = sut.getSkillsForCategory(category, in: routine)
        let routine2Skills = sut.getSkillsForCategory(category, in: routine2)

        // Then - Each routine only has its own skills
        XCTAssertEqual(routine1Skills.count, 1)
        XCTAssertEqual(routine1Skills.first?.name, "Skill for Routine 1")

        XCTAssertEqual(routine2Skills.count, 1)
        XCTAssertEqual(routine2Skills.first?.name, "Skill for Routine 2")
    }

    // MARK: - Integration Tests

    func test_FullCategoryWorkflow_AddGetRemove() throws {
        // Given
        let category = createCategory(name: "Workflow Category")
        try testContext.save()

        let sut = SkillCategoryService.shared

        // When - Add
        sut.addCategoryToRoutine(category, routine: routine)
        try testContext.save()

        // Then - Verify added
        var categories = sut.getCategoriesForRoutine(routine)
        XCTAssertEqual(categories.count, 1)
        XCTAssertEqual(categories.first?.name, "Workflow Category")

        // When - Remove
        sut.removeCategoryFromRoutine(category, routine: routine)
        try testContext.save()

        // Then - Verify removed
        categories = sut.getCategoriesForRoutine(routine)
        XCTAssertTrue(categories.isEmpty)
    }
}
