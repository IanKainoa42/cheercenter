//
//  ScoringServiceTests.swift
//  CheerCenterTests
//
//  Created by Ian Richardson on 2/18/26.
//

import CoreData
import XCTest

@testable import CheerCenter

/// Tests for ScoringService (class, not actor) integration with Core Data.
/// Verifies performAndWait-based thread safety and proper lifecycle.
@MainActor
final class ScoringServiceTests: XCTestCase {
    var testStack: SharedTestCoreDataStack!
    var testContext: NSManagedObjectContext!
    var sut: ScoringService!

    override func setUp() {
        super.setUp()
        testStack = SharedTestCoreDataStack.shared
        testContext = testStack.managedObjectContext
        try? testStack.clearAllData()
        sut = ScoringService(context: testContext)
    }

    override func tearDown() {
        sut = nil
        try? testStack.clearAllData()
        testContext?.reset()
        testContext = nil
        testStack = nil
        super.tearDown()
    }

    // MARK: - calculateRoutineScore

    func test_GivenTeamWithNoRoutine_WhenCalculatingScore_ThenReturnsNil() throws {
        // Given
        let team = testStack.createTestTeam(name: "No Routine Team")
        try testContext.save()

        // When
        let score = try sut.calculateRoutineScore(for: team)

        // Then
        XCTAssertNil(score, "Team without a routine should return nil score")
    }

    func test_GivenTeamWithSkills_WhenCalculatingScore_ThenReturnsValidScore() throws {
        // Given
        let team = testStack.createTestTeam(name: "Scoring Team")
        let routine = testStack.createTestRoutine(team: team)
        let standingSkill = testStack.createTestSkill(
            name: "Back Handspring", routine: routine, sectionOrder: 1)
        standingSkill.sectionName = "Standing Tumbling"
        let stuntSkill = testStack.createTestSkill(
            name: "Extension", routine: routine, sectionOrder: 2)
        stuntSkill.sectionName = "Stunts"
        try testContext.save()

        // When
        let score = try sut.calculateRoutineScore(for: team)

        // Then
        let unwrappedScore = try XCTUnwrap(score, "Team with skills should return a score")
        XCTAssertGreaterThan(unwrappedScore.totalScore, 0, "Score should be positive")
    }

    // MARK: - generateScoringGuidance

    func test_GivenTeamWithNoRoutine_WhenGeneratingGuidance_ThenReturnsNoRoutineMessage() throws {
        // Given
        let team = testStack.createTestTeam(name: "Guidance Team")
        try testContext.save()

        // When
        let guidance = try sut.generateScoringGuidance(for: team)

        // Then
        XCTAssertFalse(guidance.isEmpty, "Should return at least one guidance item")
        XCTAssertEqual(guidance.first?.category, "General")
        XCTAssertTrue(
            guidance.first?.message.contains("No routine") ?? false,
            "Should indicate no routine found")
    }

    // MARK: - validateRoutineCompliance

    func test_GivenEmptyRoutine_WhenValidatingCompliance_ThenFindsIssues() throws {
        // Given
        let team = testStack.createTestTeam(name: "Compliance Team")
        _ = testStack.createTestRoutine(team: team)
        try testContext.save()

        // When
        let issues = try sut.validateRoutineCompliance(for: team)

        // Then
        XCTAssertFalse(issues.isEmpty, "Empty routine should have compliance issues")
        let insufficientSkills = issues.first { $0.issue.contains("Insufficient skills") }
        XCTAssertNotNil(insufficientSkills, "Should flag insufficient skills")
    }

    // MARK: - Lifecycle

    func test_GivenScoringService_WhenReleasingReference_ThenDeallocates() {
        // Given
        var service: ScoringService? = ScoringService(context: testContext)
        weak var weakService = service

        // When
        service = nil

        // Then
        XCTAssertNil(weakService, "ScoringService should deallocate when no strong references remain")
    }
}
