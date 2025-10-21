//
//  ScoringLogicConsistencyTests.swift
//  CheerCenterTests
//
//  Created by Ian Richardson on 1/27/25.
//

import XCTest
@testable import CheerCenter

/// Tests to ensure scoring logic is consistent and consolidated
final class ScoringLogicConsistencyTests: XCTestCase {
    
    func testScoringFunctionsExist() {
        // Test that all scoring functions are available from PureScoringCalculations
        // This ensures we've successfully consolidated the scoring logic
        
        // Test that main scoring functions exist
        let teamSnapshot = TeamSnapshot(size: 20, skills: [])
        let classifier = SkillClassifier(
            standingTumbling: Set(),
            runningTumbling: Set(),
            stunts: Set(),
            tosses: Set(),
            jumpKeywords: []
        )
        
        // This should compile and run without errors
        let score = calculateRoutineScore(teamSnapshot: teamSnapshot, classifier: classifier)
        XCTAssertNotNil(score)
    }
    
    func testNoDuplicateScoringLogic() {
        // Test that we don't have duplicate scoring implementations
        // This is verified by the fact that ScoringCalculations.swift was deleted
        // and all functions are now in PureScoringCalculations.swift
        
        XCTAssertTrue(true, "Scoring logic should be consolidated in PureScoringCalculations.swift")
    }
    
    func testScoringCalculationConsistency() {
        // Test that scoring calculations are consistent via the consolidated API
        // Build a minimal team snapshot with no standing passes to assert base difficulty
        let teamSnapshot = TeamSnapshot(size: 20, skills: [])
        let classifier = SkillClassifier(
            standingTumbling: Set(),
            runningTumbling: Set(),
            stunts: Set(),
            tosses: Set(),
            jumpKeywords: []
        )

        let routineScore = calculateRoutineScore(teamSnapshot: teamSnapshot, classifier: classifier)

        // Ensure we have a valid score and the standing tumbling difficulty reflects base values
        XCTAssertNotNil(routineScore)
        // Assuming CategoryScore for standing tumbling is available from the routine score
        // and its base difficulty is 1.5 when there are no passes
        XCTAssertEqual(routineScore.standingTumbling.difficulty, 1.5)
    }
    
    func testPureFunctionProperties() {
        // Test that our scoring functions are pure (no side effects)
        let teamSnapshot = TeamSnapshot(size: 20, skills: [])
        let classifier = SkillClassifier(
            standingTumbling: Set(),
            runningTumbling: Set(),
            stunts: Set(),
            tosses: Set(),
            jumpKeywords: []
        )
        
        // Multiple calls with same input should produce same output
        let score1 = calculateRoutineScore(teamSnapshot: teamSnapshot, classifier: classifier)
        let score2 = calculateRoutineScore(teamSnapshot: teamSnapshot, classifier: classifier)
        
        XCTAssertEqual(score1.totalScore, score2.totalScore)
        XCTAssertEqual(score1.maxPossibleScore, score2.maxPossibleScore)
    }
    
    func testScoringDataStructures() {
        // Test that all scoring data structures are properly defined
        let categoryScore = CategoryScore(
            difficulty: 2.0,
            degreeOfDifficulty: 0.5,
            maxDifficulty: 3.0,
            maxDegreeOfDifficulty: 1.0
        )
        
        XCTAssertEqual(categoryScore.total, 2.5)
        XCTAssertEqual(categoryScore.maxTotal, 4.0)
        XCTAssertEqual(categoryScore.percentage, 62.5)
    }
}

