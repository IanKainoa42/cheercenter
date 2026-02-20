//
//  SkillCategoryServiceThreadSafetyTests.swift
//  CheerCenterTests
//
//  Created by Ian Richardson on 2/18/26.
//

import CoreData
import XCTest

@testable import CheerCenter

/// Tests for SkillCategoryService performAndWait wrappers and injected context support.
@MainActor
final class SkillCategoryServiceThreadSafetyTests: XCTestCase {
    var testStack: SharedTestCoreDataStack!
    var testContext: NSManagedObjectContext!
    var sut: SkillCategoryService!

    override func setUp() {
        super.setUp()
        testStack = SharedTestCoreDataStack.shared
        testContext = testStack.managedObjectContext
        try? testStack.clearAllData()
        sut = SkillCategoryService(context: testContext)
    }

    override func tearDown() {
        sut = nil
        try? testStack.clearAllData()
        testContext?.reset()
        testContext = nil
        testStack = nil
        super.tearDown()
    }

    // MARK: - getAllCategories

    func test_GivenInjectedContext_WhenGettingAllCategories_ThenReturnsCategories() throws {
        // Given
        let category = SkillCategory(context: testContext)
        category.name = "Standing Tumbling"
        category.displayOrder = 1
        try testContext.save()

        // When
        let categories = sut.getAllCategories()

        // Then
        XCTAssertFalse(categories.isEmpty, "Should return at least the created category")
        XCTAssertTrue(
            categories.contains { $0.name == "Standing Tumbling" },
            "Should contain the created category")
    }

    // MARK: - getCategory(by:)

    func test_GivenInjectedContext_WhenGettingCategoryByName_ThenReturnsCorrectCategory() throws {
        // Given
        let category = SkillCategory(context: testContext)
        category.name = "Stunts"
        category.displayOrder = 2
        try testContext.save()

        // When
        let result = sut.getCategory(by: "Stunts")

        // Then
        XCTAssertNotNil(result, "Should find category by name")
        XCTAssertEqual(result?.name, "Stunts")
    }

    func test_GivenNoMatchingCategory_WhenGettingByName_ThenReturnsNil() {
        // Given: empty context (no categories)

        // When
        let result = sut.getCategory(by: "Nonexistent Category")

        // Then
        XCTAssertNil(result, "Should return nil for nonexistent category name")
    }

    // MARK: - Lifecycle

    func test_GivenService_WhenReleasingReference_ThenDeallocates() {
        // Given
        var service: SkillCategoryService? = SkillCategoryService(context: testContext)
        weak var weakService = service

        // When
        service = nil

        // Then
        XCTAssertNil(
            weakService,
            "SkillCategoryService should deallocate when no strong references remain")
    }
}
