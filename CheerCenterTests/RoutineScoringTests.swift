//
//  RoutineScoringTests.swift
//  CheerCenterTests
//
//  Created by Ian Richardson on 1/27/25.
//

import CheerRulesKit
import XCTest

@testable import CheerCenter

/// Comprehensive tests for routine scoring calculations
/// Tests all scoring functions with known inputs and expected outputs
final class RoutineScoringTests: XCTestCase {
    // MARK: - Test Data Setup

    private var testClassifier: SkillClassifier!
    private var testTeamSnapshot: TeamSnapshot!

    override func setUp() {
        super.setUp()

        // Create test skill classifier
        testClassifier = SkillClassifier()

        // Create test team snapshot with various skill types
        let testSkills = [
            // Standing tumbling skills
            SkillSnapshot(
                name: "BACK HANDSPRING",
                difficulty: "Level Appropriate",
                sectionName: "Standing Tumbling",
                stuntGroupHasMembers: false,
                athleteCount: 8,
                groupCount: 0,
                athleteIDs: [],
                tags: [.standing, .tumbling]
            ),
            SkillSnapshot(
                name: "BACK TUCK",
                difficulty: "Advanced",
                sectionName: "Standing Tumbling",
                stuntGroupHasMembers: false,
                athleteCount: 6,
                groupCount: 0,
                athleteIDs: [],
                tags: [.standing, .tumbling]
            ),

            // Running tumbling skills
            SkillSnapshot(
                name: "ROUNDOFF BACK HANDSPRING",
                difficulty: "Level Appropriate",
                sectionName: "Running Tumbling",
                stuntGroupHasMembers: false,
                athleteCount: 10,
                groupCount: 0,
                athleteIDs: [],
                tags: [.running, .tumbling]
            ),
            SkillSnapshot(
                name: "ROUNDOFF BACK TUCK",
                difficulty: "Advanced",
                sectionName: "Running Tumbling",
                stuntGroupHasMembers: false,
                athleteCount: 8,
                groupCount: 0,
                athleteIDs: [],
                tags: [.running, .tumbling]
            ),

            // Stunt skills
            SkillSnapshot(
                name: "LIB",
                difficulty: "Level Appropriate",
                sectionName: "Stunts",
                stuntGroupHasMembers: true,
                athleteCount: 4,
                groupCount: 1,
                athleteIDs: [],
                tags: [.stunt]
            ),
            SkillSnapshot(
                name: "EXTENSION",
                difficulty: "Advanced",
                sectionName: "Stunts",
                stuntGroupHasMembers: true,
                athleteCount: 3,
                groupCount: 1,
                athleteIDs: [],
                tags: [.stunt]
            ),

            // Toss skills
            SkillSnapshot(
                name: "TOSS TO LIB",
                difficulty: "Level Appropriate",
                sectionName: "Tosses",
                stuntGroupHasMembers: true,
                athleteCount: 6,
                groupCount: 1,
                athleteIDs: [],
                tags: [.toss]
            ),

            // Jump skills
            SkillSnapshot(
                name: "TOE TOUCH",
                difficulty: "Level Appropriate",
                sectionName: "Jumps",
                stuntGroupHasMembers: false,
                athleteCount: 12,
                groupCount: 0,
                athleteIDs: [],
                tags: [.jump]
            ),

            // Pyramid skills
            SkillSnapshot(
                name: "PYRAMID TRANSITION",
                difficulty: "Level Appropriate",
                sectionName: "Pyramid",
                stuntGroupHasMembers: true,
                athleteCount: 8,
                groupCount: 1,
                athleteIDs: [],
                tags: [.pyramid]
            ),
        ]

        testTeamSnapshot = TeamSnapshot(size: 20, skills: testSkills)
    }

    override func tearDown() {
        testClassifier = nil
        testTeamSnapshot = nil
        super.tearDown()
    }

    // MARK: - Test 1: Complete Routine Score Calculation

    func testCalculateRoutineScore_CompleteRoutine() {
        // Given: Team snapshot with all skill categories
        // When: Calculate complete routine score
        let score = calculateRoutineScore(
            teamSnapshot: testTeamSnapshot, classifier: testClassifier)

        // Then: Verify all categories have valid scores
        XCTAssertNotNil(score, "Routine score should not be nil")

        // Verify standing tumbling score
        XCTAssertGreaterThan(
            score.standingTumbling.difficulty, 0, "Standing tumbling should have difficulty points")
        XCTAssertGreaterThanOrEqual(
            score.standingTumbling.degreeOfDifficulty, 0,
            "Standing tumbling should have non-negative DoD points")

        // Verify running tumbling score
        XCTAssertGreaterThan(
            score.runningTumbling.difficulty, 0, "Running tumbling should have difficulty points")
        XCTAssertGreaterThanOrEqual(
            score.runningTumbling.degreeOfDifficulty, 0,
            "Running tumbling should have non-negative DoD points")

        // Verify stunts score
        XCTAssertGreaterThan(score.stunts.difficulty, 0, "Stunts should have difficulty points")
        XCTAssertGreaterThanOrEqual(
            score.stunts.degreeOfDifficulty, 0, "Stunts DoD should be non-negative")

        // Verify tosses score
        XCTAssertGreaterThan(score.tosses.difficulty, 0, "Tosses should have difficulty points")

        // Verify jumps score
        XCTAssertGreaterThan(score.jumps.difficulty, 0, "Jumps should have difficulty points")

        // Verify pyramid score
        XCTAssertGreaterThan(score.pyramid.difficulty, 0, "Pyramid should have difficulty points")

        // Verify total score calculation
        let expectedTotal =
            score.standingTumbling.total + score.runningTumbling.total + score.stunts.total
            + score.tosses.total + score.jumps.total + score.pyramid.total
        XCTAssertEqual(
            score.totalScore, expectedTotal, "Total score should equal sum of category scores")

        // Verify percentage calculation
        XCTAssertGreaterThan(score.overallPercentage, 0, "Overall percentage should be positive")
        XCTAssertLessThanOrEqual(
            score.overallPercentage, 100, "Overall percentage should not exceed 100%")
    }

    // MARK: - Test 2: Empty Routine Score Calculation

    func testCalculateRoutineScore_EmptyRoutine() {
        // Given: Empty team snapshot
        let emptySnapshot = TeamSnapshot(size: 20, skills: [])

        // When: Calculate routine score
        let score = calculateRoutineScore(teamSnapshot: emptySnapshot, classifier: testClassifier)

        // Then: Verify base scores are returned
        XCTAssertNotNil(score, "Empty routine should still return a score")

        // Verify standing tumbling has low difficulty (2.0) - no level-appropriate skills
        XCTAssertEqual(
            score.standingTumbling.difficulty, 2.0,
            "Empty routine should have low standing tumbling difficulty")
        XCTAssertEqual(
            score.standingTumbling.degreeOfDifficulty, 0,
            "Empty routine should have no standing tumbling DoD")

        // Verify other categories have minimum scores
        XCTAssertEqual(
            score.runningTumbling.difficulty, 2.0,
            "Empty routine should have low running tumbling difficulty")
        XCTAssertEqual(
            score.stunts.difficulty, 3.5, "Empty routine should have base stunts difficulty")
        XCTAssertEqual(
            score.tosses.difficulty, 1.0, "Empty routine should have minimum tosses difficulty")
        XCTAssertEqual(score.jumps.difficulty, 0.5, "Empty routine should have minimum jumps difficulty")
        XCTAssertEqual(
            score.pyramid.difficulty, 2.5, "Empty routine should have low pyramid difficulty")
    }

    // MARK: - Test 3: Scoring Guidance Generation

    func testGenerateScoringGuidance_VariousScenarios() {
        // Given: Different category scores
        let lowScore = CategoryScore(
            difficulty: 1.0,
            degreeOfDifficulty: 0.2,
            maxDifficulty: 3.0,
            maxDegreeOfDifficulty: 1.0
        )  // 30% - needs improvement

        let highScore = CategoryScore(
            difficulty: 2.8,
            degreeOfDifficulty: 0.9,
            maxDifficulty: 3.0,
            maxDegreeOfDifficulty: 1.0
        )  // 92.5% - excellent

        let mediumScore = CategoryScore(
            difficulty: 2.0,
            degreeOfDifficulty: 0.5,
            maxDifficulty: 3.0,
            maxDegreeOfDifficulty: 1.0
        )  // 62.5% - good

        // When: Generate guidance for different scenarios
        let lowGuidance = generateScoringGuidance(
            standingScore: lowScore,
            runningScore: mediumScore,
            stuntsScore: highScore,
            teamSize: 15
        )

        let smallTeamGuidance = generateScoringGuidance(
            standingScore: mediumScore,
            runningScore: mediumScore,
            stuntsScore: mediumScore,
            teamSize: 8
        )

        // Then: Verify appropriate guidance is generated
        XCTAssertFalse(lowGuidance.isEmpty, "Low scores should generate guidance")

        // Check for standing tumbling guidance (low score)
        let standingGuidance = lowGuidance.first { $0.category == "Standing Tumbling" }
        XCTAssertNotNil(standingGuidance, "Low standing tumbling should generate guidance")
        XCTAssertEqual(standingGuidance?.priority, .high, "Low scores should have high priority")

        // Check for running tumbling guidance (medium score)
        let runningGuidance = lowGuidance.first { $0.category == "Running Tumbling" }
        XCTAssertNotNil(runningGuidance, "Medium running tumbling should generate guidance")
        XCTAssertEqual(runningGuidance?.priority, .high, "Medium scores should have high priority")

        // Check for stunts guidance (high score)
        let stuntsGuidance = lowGuidance.first { $0.category == "Stunts" }
        XCTAssertNil(stuntsGuidance, "High stunts score should not generate guidance")

        // Check for team size guidance
        let teamSizeGuidance = smallTeamGuidance.first { $0.category == "Team Size" }
        XCTAssertNotNil(teamSizeGuidance, "Small team should generate team size guidance")
        XCTAssertEqual(
            teamSizeGuidance?.priority, .medium, "Team size guidance should have medium priority")
    }

    // MARK: - Test 4: Pyramid Skills Extraction

    func testExtractPyramidSkills_VariousSections() {
        // Given: Team snapshot with pyramid and non-pyramid skills
        let pyramidSkills = [
            SkillSnapshot(
                name: "PYRAMID TRANSITION",
                difficulty: "Level Appropriate",
                sectionName: "Pyramid",
                stuntGroupHasMembers: true,
                athleteCount: 8,
                groupCount: 1,
                athleteIDs: [],
                tags: [.pyramid]
            ),
            SkillSnapshot(
                name: "PYRAMID DISMOUNT",
                difficulty: "Advanced",
                sectionName: "Pyramid Dismount",
                stuntGroupHasMembers: true,
                athleteCount: 6,
                groupCount: 1,
                athleteIDs: [],
                tags: [.pyramid]
            ),
            SkillSnapshot(
                name: "REGULAR SKILL",
                difficulty: "Level Appropriate",
                sectionName: "Stunts",
                stuntGroupHasMembers: true,
                athleteCount: 4,
                groupCount: 1,
                athleteIDs: [],
                tags: [.stunt]
            ),
        ]

        let snapshot = TeamSnapshot(size: 20, skills: pyramidSkills)

        // When: Extract pyramid skills
        let extractedSkills = extractPyramidSkills(
            teamSnapshot: snapshot, classifier: testClassifier)

        // Then: Verify only pyramid skills are extracted
        XCTAssertEqual(extractedSkills.count, 2, "Should extract 2 pyramid skills")
        XCTAssertTrue(
            extractedSkills.contains("PYRAMID TRANSITION"), "Should contain pyramid transition")
        XCTAssertTrue(
            extractedSkills.contains("PYRAMID DISMOUNT"), "Should contain pyramid dismount")
        XCTAssertFalse(
            extractedSkills.contains("REGULAR SKILL"), "Should not contain non-pyramid skills")
    }

    // MARK: - Test 5: Skill Classification Accuracy

    func testSkillClassification_Accuracy() {
        // Given: Skills with known categories
        let standingSkill = SkillSnapshot(
            name: "BACK HANDSPRING",
            difficulty: "Level Appropriate",
            sectionName: "Standing Tumbling",
            stuntGroupHasMembers: false,
            athleteCount: 8,
            groupCount: 0,
            athleteIDs: [],
            tags: [.standing, .tumbling]
        )

        let runningSkill = SkillSnapshot(
            name: "ROUNDOFF BACK TUCK",
            difficulty: "Advanced",
            sectionName: "Running Tumbling",
            stuntGroupHasMembers: false,
            athleteCount: 6,
            groupCount: 0,
            athleteIDs: [],
            tags: [.running, .tumbling]
        )

        let stuntSkill = SkillSnapshot(
            name: "LIB",
            difficulty: "Level Appropriate",
            sectionName: "Stunts",
            stuntGroupHasMembers: true,
            athleteCount: 4,
            groupCount: 1,
            athleteIDs: [],
            tags: [.stunt]
        )

        let tossSkill = SkillSnapshot(
            name: "TOSS TO LIB",
            difficulty: "Level Appropriate",
            sectionName: "Tosses",
            stuntGroupHasMembers: true,
            athleteCount: 6,
            groupCount: 1,
            athleteIDs: [],
            tags: [.toss]
        )

        let jumpSkill = SkillSnapshot(
            name: "TOE TOUCH",
            difficulty: "Level Appropriate",
            sectionName: "Jumps",
            stuntGroupHasMembers: false,
            athleteCount: 12,
            groupCount: 0,
            athleteIDs: [],
            tags: [.jump]
        )

        // When: Test classification accuracy using tags (the actual scoring code path)
        XCTAssertTrue(
            testClassifier.isStandingTumblingSkill(standingSkill.tags),
            "Should classify standing tumbling correctly")
        XCTAssertTrue(
            testClassifier.isRunningTumblingSkill(runningSkill.tags),
            "Should classify running tumbling correctly")
        XCTAssertTrue(
            testClassifier.isStuntSkill(stuntSkill.tags), "Should classify stunts correctly")
        XCTAssertTrue(
            testClassifier.isTossSkill(tossSkill.tags), "Should classify tosses correctly")
        XCTAssertTrue(testClassifier.isJumpSkill(jumpSkill.tags), "Should classify jumps correctly")

        // Test negative cases
        XCTAssertFalse(
            testClassifier.isStandingTumblingSkill(runningSkill.tags),
            "Should not misclassify running as standing")
        XCTAssertFalse(
            testClassifier.isRunningTumblingSkill(standingSkill.tags),
            "Should not misclassify standing as running")
        XCTAssertFalse(
            testClassifier.isStuntSkill(jumpSkill.tags), "Should not misclassify jumps as stunts")
    }

    // MARK: - Test 6: Edge Cases and Boundary Conditions

    func testScoringCalculations_EdgeCases() {
        // Given: Edge case scenarios

        // Test with single skill
        let singleSkillSnapshot = TeamSnapshot(
            size: 20,
            skills: [
                SkillSnapshot(
                    name: "BACK HANDSPRING",
                    difficulty: "Level Appropriate",
                    sectionName: "Standing Tumbling",
                    stuntGroupHasMembers: false,
                    athleteCount: 20,
                    groupCount: 0,
                    athleteIDs: [],
                    tags: [.standing, .tumbling]
                ),
            ]
        )

        // Test with very small team
        let smallTeamSnapshot = TeamSnapshot(
            size: 5,
            skills: [
                SkillSnapshot(
                    name: "BACK HANDSPRING",
                    difficulty: "Level Appropriate",
                    sectionName: "Standing Tumbling",
                    stuntGroupHasMembers: false,
                    athleteCount: 5,
                    groupCount: 0,
                    athleteIDs: [],
                    tags: [.standing, .tumbling]
                ),
            ]
        )

        // Test with very large team
        let largeTeamSnapshot = TeamSnapshot(
            size: 50,
            skills: [
                SkillSnapshot(
                    name: "BACK HANDSPRING",
                    difficulty: "Level Appropriate",
                    sectionName: "Standing Tumbling",
                    stuntGroupHasMembers: false,
                    athleteCount: 50,
                    groupCount: 0,
                    athleteIDs: [],
                    tags: [.standing, .tumbling]
                ),
            ]
        )

        // When: Calculate scores for edge cases
        let singleSkillScore = calculateRoutineScore(
            teamSnapshot: singleSkillSnapshot, classifier: testClassifier)
        let smallTeamScore = calculateRoutineScore(
            teamSnapshot: smallTeamSnapshot, classifier: testClassifier)
        let largeTeamScore = calculateRoutineScore(
            teamSnapshot: largeTeamSnapshot, classifier: testClassifier)

        // Then: Verify edge cases are handled correctly
        XCTAssertNotNil(singleSkillScore, "Single skill should produce valid score")
        XCTAssertNotNil(smallTeamScore, "Small team should produce valid score")
        XCTAssertNotNil(largeTeamScore, "Large team should produce valid score")

        // Verify scores are reasonable
        XCTAssertGreaterThan(
            singleSkillScore.totalScore, 0, "Single skill should have positive score")
        XCTAssertGreaterThan(smallTeamScore.totalScore, 0, "Small team should have positive score")
        XCTAssertGreaterThan(largeTeamScore.totalScore, 0, "Large team should have positive score")

        // Verify percentages are within bounds
        XCTAssertGreaterThanOrEqual(
            singleSkillScore.overallPercentage, 0, "Single skill percentage should be non-negative")
        XCTAssertLessThanOrEqual(
            singleSkillScore.overallPercentage, 100,
            "Single skill percentage should not exceed 100%")

        // Test with nil section names
        let nilSectionSnapshot = TeamSnapshot(
            size: 20,
            skills: [
                SkillSnapshot(
                    name: "UNKNOWN SKILL",
                    difficulty: "Level Appropriate",
                    sectionName: nil,
                    stuntGroupHasMembers: false,
                    athleteCount: 10,
                    groupCount: 0,
                    athleteIDs: [],
                    tags: []
                ),
            ]
        )

        let nilSectionScore = calculateRoutineScore(
            teamSnapshot: nilSectionSnapshot, classifier: testClassifier)
        XCTAssertNotNil(nilSectionScore, "Nil section name should not crash")

        // Test with empty skill names
        let emptyNameSnapshot = TeamSnapshot(
            size: 20,
            skills: [
                SkillSnapshot(
                    name: "",
                    difficulty: "Level Appropriate",
                    sectionName: "Standing Tumbling",
                    stuntGroupHasMembers: false,
                    athleteCount: 10,
                    groupCount: 0,
                    athleteIDs: [],
                    tags: []
                ),
            ]
        )

        let emptyNameScore = calculateRoutineScore(
            teamSnapshot: emptyNameSnapshot, classifier: testClassifier)
        XCTAssertNotNil(emptyNameScore, "Empty skill name should not crash")
    }
}

// MARK: - Tagging Service Tests

final class TaggingServiceTests: XCTestCase {
    func testGenerateBasicTags() {
        // Test basic category-based generation
        let stuntTags = TaggingService.generateTags(
            for: "Basic Stunt", category: "Stunts", difficulty: "Level Appropriate", level: 1)
        XCTAssertTrue(stuntTags.contains(.stunt))
        XCTAssertTrue(stuntTags.contains(.level(1)))

        let tossTags = TaggingService.generateTags(
            for: "Ball kick", category: "Tosses", difficulty: "Level Appropriate", level: 4)
        XCTAssertTrue(tossTags.contains(.toss))

        let stuntWithTossWordTags = TaggingService.generateTags(
            for: "Toss hands press extended 1 leg stunt", category: "Stunts",
            difficulty: "Level Appropriate", level: 4)
        XCTAssertTrue(stuntWithTossWordTags.contains(.stunt))
        XCTAssertFalse(stuntWithTossWordTags.contains(.toss))

        let tumblingTags = TaggingService.generateTags(
            for: "Forward Roll", category: "Standing Tumbling", difficulty: "Level Appropriate",
            level: 1)
        XCTAssertTrue(tumblingTags.contains(.tumbling))
        XCTAssertTrue(tumblingTags.contains(.standing))

        let runningTags = TaggingService.generateTags(
            for: "Roundoff", category: "Running Tumbling", difficulty: "Level Appropriate", level: 2
        )
        XCTAssertTrue(runningTags.contains(.tumbling))
        XCTAssertTrue(runningTags.contains(.running))

        let jumpTags = TaggingService.generateTags(
            for: "Toe Touch", category: "Jumps", difficulty: "", level: 0)
        XCTAssertTrue(jumpTags.contains(.jump))
    }

    func testGenerateAttributeTags() {
        // Test extraction of attributes from name
        let coedTags = TaggingService.generateTags(
            for: "Coed Walk In", category: "Stunts", difficulty: "Elite", level: 4)
        XCTAssertTrue(coedTags.contains(.coed))
        XCTAssertTrue(coedTags.contains(.stunt))
        XCTAssertTrue(coedTags.contains(.difficulty("Elite")))

        let switchUpTags = TaggingService.generateTags(
            for: "Switch Up to Lib", category: "Stunts", difficulty: "Elite", level: 5)
        XCTAssertTrue(switchUpTags.contains(.switchUp))
        XCTAssertTrue(switchUpTags.contains(.lib))
        XCTAssertTrue(switchUpTags.contains(.release))  // Switch up implies release based on logic

        let twistTags = TaggingService.generateTags(
            for: "Full Up", category: "Stunts", difficulty: "Elite", level: 5)
        XCTAssertTrue(twistTags.contains(.twist(1.0)))

        let quarterTags = TaggingService.generateTags(
            for: "1/4 Turn", category: "Stunts", difficulty: "", level: 3)
        XCTAssertTrue(quarterTags.contains(.twist(0.25)))
    }

    func testDifficultyNormalization() {
        let eliteTags = TaggingService.generateTags(
            for: "Skill", category: "Stunts", difficulty: "Elite Skill", level: 1)
        XCTAssertTrue(eliteTags.contains(.difficulty("Elite")))

        let advancedTags = TaggingService.generateTags(
            for: "Skill", category: "Stunts", difficulty: "Advanced Skill", level: 1)
        XCTAssertTrue(advancedTags.contains(.difficulty("Advanced")))

        let normalTags = TaggingService.generateTags(
            for: "Skill", category: "Stunts", difficulty: "Some other text", level: 1)
        XCTAssertTrue(normalTags.contains(.difficulty("Level Appropriate")))
    }

    func testLevelSpecificTags() {
        let prepTags = TaggingService.generateTags(
            for: "Prep Level Lib", category: "Stunts", difficulty: "", level: 1)
        XCTAssertTrue(prepTags.contains(.prepLevel))
        XCTAssertTrue(prepTags.contains(.lib))

        let extendedTags = TaggingService.generateTags(
            for: "Extension", category: "Stunts", difficulty: "", level: 1)
        XCTAssertTrue(extendedTags.contains(.extendedLevel))
    }
}
