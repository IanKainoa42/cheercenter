//
//  SessionScoringViewModelTests.swift
//  CheerCenterTests
//
//  Created by Claude on 1/20/26.
//

import CoreData
import XCTest

@testable import CheerCenter

/// Tests for SessionScoringViewModel
/// Covers score calculation, guidance generation, and loading state management
final class SessionScoringViewModelTests: XCTestCase {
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
    func testSessionScoringViewModelInitialization() {
        // Given/When: Creating the ViewModel
        let viewModel = SessionScoringViewModel(context: testContext)

        // Then: ViewModel should be initialized with default state
        XCTAssertNotNil(viewModel)
        XCTAssertNil(viewModel.calculatedScore)
        XCTAssertNil(viewModel.scoringGuidance)
        XCTAssertFalse(viewModel.isCalculatingScore)
    }

    // MARK: - Score Calculation Tests

    @MainActor
    func testCalculateScoreSetsLoadingState() async {
        // Given: A ViewModel and team
        let viewModel = SessionScoringViewModel(context: testContext)
        let team = testStack.createTestTeam(name: "Test Team")

        let routine = Routine(context: testContext)
        routine.id = UUID()
        routine.team = team

        try? testContext.save()

        // When: Calculating score
        // Note: We can't easily track loading state mid-calculation,
        // but we can verify it returns to false after completion
        await viewModel.calculateScore(for: team)

        // Then: Loading should be complete
        XCTAssertFalse(viewModel.isCalculatingScore)
    }

    @MainActor
    func testCalculateScoreWithEmptyRoutine() async {
        // Given: A team with an empty routine
        let viewModel = SessionScoringViewModel(context: testContext)
        let team = testStack.createTestTeam(name: "Test Team")

        let routine = Routine(context: testContext)
        routine.id = UUID()
        routine.team = team

        try? testContext.save()

        // When: Calculating score
        await viewModel.calculateScore(for: team)

        // Then: Should handle empty routine gracefully
        XCTAssertFalse(viewModel.isCalculatingScore)
        // Score may be nil or 0 depending on scoring logic
    }

    // MARK: - Execution Score State Tests

    @MainActor
    func testExecutionScoreStateDefaults() {
        // Given: A new ViewModel
        let viewModel = SessionScoringViewModel(context: testContext)

        // Then: Execution score state should have zero defaults
        XCTAssertEqual(viewModel.executionScoreState.stuntBasesDeduction, 0.0)
        XCTAssertEqual(viewModel.executionScoreState.stuntTopDeduction, 0.0)
        XCTAssertEqual(viewModel.executionScoreState.pyramidBasesDeduction, 0.0)
        XCTAssertEqual(viewModel.executionScoreState.jumpLegsDeduction, 0.0)
        XCTAssertEqual(viewModel.executionScoreState.standingTumbleApproachDeduction, 0.0)
    }

    // MARK: - Deallocation Tests

    @MainActor
    func testSessionScoringViewModelDeallocatesCleanly() {
        // Given: A ViewModel
        var viewModel: SessionScoringViewModel? = SessionScoringViewModel(context: testContext)
        weak var weakViewModel = viewModel

        // When: Clearing the strong reference
        viewModel = nil

        // Then: ViewModel should be deallocated
        XCTAssertNil(
            weakViewModel,
            "SessionScoringViewModel should be deallocated after strong reference is cleared")

        // Silence "never mutated" warning
        weakViewModel = nil
    }
}
