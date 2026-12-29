import CheerRulesKit
import XCTest

@testable import CheerCenter

/// Tests for pyramid difficulty range scoring system
final class PyramidScoringRangeTests: XCTestCase {
    // MARK: - Difficulty Range Tests
    
    func test_GivenZeroLevelSkills_ThenLowRange() {
        let range = PyramidDifficultyRange.range(forLevelAppropriateCount: 0)
        XCTAssertEqual(range, .low)
        XCTAssertEqual(range.minScore, 2.5)
        XCTAssertEqual(range.maxScore, 3.0)
    }
    
    func test_GivenTwoLevelSkills_ThenLowRange() {
        let range = PyramidDifficultyRange.range(forLevelAppropriateCount: 2)
        XCTAssertEqual(range, .low)
        XCTAssertEqual(range.minScore, 2.5)
        XCTAssertEqual(range.maxScore, 3.0)
    }
    
    func test_GivenThreeLevelSkills_ThenMidRange() {
        let range = PyramidDifficultyRange.range(forLevelAppropriateCount: 3)
        XCTAssertEqual(range, .mid)
        XCTAssertEqual(range.minScore, 3.0)
        XCTAssertEqual(range.maxScore, 3.5)
    }
    
    func test_GivenFourLevelSkills_ThenHighRange() {
        let range = PyramidDifficultyRange.range(forLevelAppropriateCount: 4)
        XCTAssertEqual(range, .high)
        XCTAssertEqual(range.minScore, 3.6)
        XCTAssertEqual(range.maxScore, 4.0)
    }
    
    func test_GivenFiveLevelSkills_ThenHighRange() {
        let range = PyramidDifficultyRange.range(forLevelAppropriateCount: 5)
        XCTAssertEqual(range, .high)
        XCTAssertEqual(range.minScore, 3.6)
        XCTAssertEqual(range.maxScore, 4.0)
    }
    
    // MARK: - Pyramid Scoring Tests
    
    func test_GivenNoSkills_ThenMinimumScore() {
        let score = PyramidCalculations.scorePyramid(
            teamSize: 20, pyramidSkills: [], levelAppropriateCount: 0)
        
        // With 0 skills and 0 level-appropriate, should be at low range minimum
        XCTAssertEqual(score.difficulty, 2.5, accuracy: 0.01)
        XCTAssertEqual(score.degreeOfDifficulty, 0.0)
        XCTAssertEqual(score.maxParticipationBonus, 0.0)
    }
    
    func test_GivenFourLevelSkillsAndThirtyTotalSkills_ThenMaximumScore() {
        let skills = Array(repeating: "Pyramid Skill", count: 30)
        let score = PyramidCalculations.scorePyramid(teamSize: 20, pyramidSkills: skills, levelAppropriateCount: 4)
        
        // With 4 level-appropriate skills and 30 total skills, should be at high range maximum
        XCTAssertEqual(score.difficulty, 4.0, accuracy: 0.01)
        XCTAssertEqual(score.degreeOfDifficulty, 0.0)
        XCTAssertEqual(score.maxParticipationBonus, 0.0)
        XCTAssertEqual(score.maxDifficulty, 4.0)
    }
    
    func test_GivenThreeLevelSkillsAndFifteenTotalSkills_ThenMidRangeHalfway() {
        let skills = Array(repeating: "Pyramid Skill", count: 15)
        let score = PyramidCalculations.scorePyramid(teamSize: 20, pyramidSkills: skills, levelAppropriateCount: 3)
        
        // With 3 level-appropriate skills (mid range: 3.0-3.5)
        // and 15 total skills (50% of 30), should be halfway in mid range
        let expectedDifficulty = 3.0 + (3.5 - 3.0) * 0.5
        XCTAssertEqual(score.difficulty, expectedDifficulty, accuracy: 0.01)
        XCTAssertEqual(score.degreeOfDifficulty, 0.0)
        XCTAssertEqual(score.maxParticipationBonus, 0.0)
    }
    
    func test_GivenFourLevelSkillsAndFifteenTotalSkills_ThenHighRangeHalfway() {
        let skills = Array(repeating: "Pyramid Skill", count: 15)
        let score = PyramidCalculations.scorePyramid(teamSize: 20, pyramidSkills: skills, levelAppropriateCount: 4)
        
        // With 4 level-appropriate skills (high range: 3.6-4.0)
        // and 15 total skills (50% of 30), should be halfway in high range
        let expectedDifficulty = 3.6 + (4.0 - 3.6) * 0.5
        XCTAssertEqual(score.difficulty, expectedDifficulty, accuracy: 0.01)
        XCTAssertEqual(score.degreeOfDifficulty, 0.0)
        XCTAssertEqual(score.maxParticipationBonus, 0.0)
    }
    
    func test_GivenMoreThanThirtySkills_ThenCappedAtThirty() {
        let skills = Array(repeating: "Pyramid Skill", count: 40)
        let score = PyramidCalculations.scorePyramid(teamSize: 20, pyramidSkills: skills, levelAppropriateCount: 4)
        
        // Should be capped at 30 skills for max difficulty
        XCTAssertEqual(score.difficulty, 4.0, accuracy: 0.01)
    }
    
    // MARK: - CategoryScore Integration Tests
    
    func test_GivenPyramidScore_ThenTotalEqualsOnlyDifficulty() {
        let score = PyramidCalculations.scorePyramid(teamSize: 20, pyramidSkills: ["Skill1", "Skill2"], levelAppropriateCount: 4)
        
        // Total should equal difficulty since DoD and MP are zero
        XCTAssertEqual(score.total, score.difficulty, accuracy: 0.01)
    }
    
    func test_GivenPyramidScore_ThenMaxTotalEqualsOnlyMaxDifficulty() {
        let score = PyramidCalculations.scorePyramid(teamSize: 20, pyramidSkills: ["Skill1"], levelAppropriateCount: 0)
        
        // Max total should equal max difficulty since max DoD and max MP are zero
        XCTAssertEqual(score.maxTotal, 4.0, accuracy: 0.01)
    }
}
