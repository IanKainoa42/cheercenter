import XCTest
@testable import CheerCenter

final class ScoringCalculationsTests: XCTestCase {
    
    // MARK: - Standing Tumbling Tests
    
    func testStandingTumblingDifficultyHigh() {
        // Given
        let teamSize = 20
        let countAttemptingLevelPass = 12 // Most threshold for team size 20
        
        // When
        let difficulty = standingTumblingDifficulty(teamSize: teamSize, countAttemptingLevelPass: countAttemptingLevelPass)
        
        // Then
        XCTAssertEqual(difficulty, .high)
        XCTAssertEqual(difficulty.rawValue, 3.0)
    }
    
    func testStandingTumblingDifficultyMid() {
        // Given
        let teamSize = 20
        let countAttemptingLevelPass = 9 // Majority threshold for team size 20
        
        // When
        let difficulty = standingTumblingDifficulty(teamSize: teamSize, countAttemptingLevelPass: countAttemptingLevelPass)
        
        // Then
        XCTAssertEqual(difficulty, .mid)
        XCTAssertEqual(difficulty.rawValue, 2.5)
    }
    
    func testStandingTumblingDifficultyBase() {
        // Given
        let teamSize = 20
        let countAttemptingLevelPass = 5 // Below majority threshold
        
        // When
        let difficulty = standingTumblingDifficulty(teamSize: teamSize, countAttemptingLevelPass: countAttemptingLevelPass)
        
        // Then
        XCTAssertEqual(difficulty, .base)
        XCTAssertEqual(difficulty.rawValue, 1.5)
    }
    
    func testStandingTumblingDoDWithEliteMajority() {
        // Given
        let teamSize = 20
        let passes = [
            StandingPass(skillId: "elite1", skillName: "Elite Skill 1", tier: .elite, participants: 9, isLevelAppropriate: false), // Majority
            StandingPass(skillId: "advanced1", skillName: "Advanced Skill 1", tier: .advanced, participants: 12, isLevelAppropriate: false) // Most
        ]
        
        // When
        let dod = standingDoD(teamSize: teamSize, passes: passes)
        
        // Then
        XCTAssertEqual(dod, 0.4) // Elite majority (0.4) + Advanced most (0.4) = 0.8, capped at 1.0
    }
    
    func testStandingTumblingDoDWithLevelMajority() {
        // Given
        let teamSize = 20
        let passes = [
            StandingPass(skillId: "level1", skillName: "Level Skill 1", tier: .level, participants: 9, isLevelAppropriate: true), // Majority
            StandingPass(skillId: "level2", skillName: "Level Skill 2", tier: .level, participants: 12, isLevelAppropriate: true) // Most
        ]
        
        // When
        let dod = standingDoD(teamSize: teamSize, passes: passes)
        
        // Then
        XCTAssertEqual(dod, 0.2) // Level majority (0.2) only
    }
    
    func testStandingTumblingDoDWithNoValidPasses() {
        // Given
        let teamSize = 20
        let passes = [
            StandingPass(skillId: "level1", skillName: "Level Skill 1", tier: .level, participants: 5, isLevelAppropriate: true) // Below majority
        ]
        
        // When
        let dod = standingDoD(teamSize: teamSize, passes: passes)
        
        // Then
        XCTAssertEqual(dod, 0.0)
    }
    
    func testScoreStandingTumblingComplete() {
        // Given
        let teamSize = 20
        let countAttemptingLevelPass = 12
        let passes = [
            StandingPass(skillId: "elite1", skillName: "Elite Skill 1", tier: .elite, participants: 9, isLevelAppropriate: false),
            StandingPass(skillId: "advanced1", skillName: "Advanced Skill 1", tier: .advanced, participants: 12, isLevelAppropriate: false)
        ]
        
        // When
        let result = scoreStandingTumbling(teamSize: teamSize, countAttemptingLevelPass: countAttemptingLevelPass, passes: passes)
        
        // Then
        XCTAssertEqual(result.difficulty, .high)
        XCTAssertEqual(result.degreeOfDifficulty, 0.8)
        XCTAssertEqual(result.categoryScore.difficulty, 3.0)
        XCTAssertEqual(result.categoryScore.degreeOfDifficulty, 0.8)
        XCTAssertEqual(result.categoryScore.maxDifficulty, 3.0)
        XCTAssertEqual(result.categoryScore.maxDegreeOfDifficulty, 1.0)
    }
    
    // MARK: - Running Tumbling Tests
    
    func testRunningTumblingDoDWithEliteMost() {
        // Given
        let teamSize = 20
        let passes = [
            RunningPass(skillId: "elite1", skillName: "Elite Running Skill", tier: .elite, participants: 12, isLevelAppropriate: false) // Most
        ]
        
        // When
        let dod = runningDoD(teamSize: teamSize, passes: passes)
        
        // Then
        XCTAssertEqual(dod, 0.5)
    }
    
    func testRunningTumblingDoDWithAdvancedMost() {
        // Given
        let teamSize = 20
        let passes = [
            RunningPass(skillId: "advanced1", skillName: "Advanced Running Skill", tier: .advanced, participants: 12, isLevelAppropriate: false) // Most
        ]
        
        // When
        let dod = runningDoD(teamSize: teamSize, passes: passes)
        
        // Then
        XCTAssertEqual(dod, 0.3)
    }
    
    func testRunningTumblingMaxParticipationWithEliteMax() {
        // Given
        let teamSize = 20
        let passes = [
            RunningPass(skillId: "elite1", skillName: "Elite Running Skill", tier: .elite, participants: 18, isLevelAppropriate: false) // Max
        ]
        
        // When
        let maxParticipation = runningMaxParticipation(teamSize: teamSize, passes: passes)
        
        // Then
        XCTAssertEqual(maxParticipation, 0.5)
    }
    
    func testRunningTumblingMaxParticipationWithLevelMax() {
        // Given
        let teamSize = 20
        let passes = [
            RunningPass(skillId: "level1", skillName: "Level Running Skill", tier: .level, participants: 18, isLevelAppropriate: true) // Max
        ]
        
        // When
        let maxParticipation = runningMaxParticipation(teamSize: teamSize, passes: passes)
        
        // Then
        XCTAssertEqual(maxParticipation, 0.3)
    }
    
    func testScoreRunningTumblingComplete() {
        // Given
        let teamSize = 20
        let countAttemptingLevelPass = 12
        let passes = [
            RunningPass(skillId: "elite1", skillName: "Elite Running Skill", tier: .elite, participants: 12, isLevelAppropriate: false),
            RunningPass(skillId: "elite2", skillName: "Elite Running Skill 2", tier: .elite, participants: 18, isLevelAppropriate: false)
        ]
        
        // When
        let result = scoreRunningTumbling(teamSize: teamSize, countAttemptingLevelPass: countAttemptingLevelPass, passes: passes)
        
        // Then
        XCTAssertEqual(result.difficulty, .high)
        XCTAssertEqual(result.degreeOfDifficulty, 0.5)
        XCTAssertEqual(result.maxParticipation, 0.5)
        XCTAssertEqual(result.categoryScore.difficulty, 3.0)
        XCTAssertEqual(result.categoryScore.degreeOfDifficulty, 1.0) // 0.5 + 0.5
        XCTAssertEqual(result.categoryScore.maxDifficulty, 3.0)
        XCTAssertEqual(result.categoryScore.maxDegreeOfDifficulty, 1.0) // 0.5 + 0.5
    }
    
    // MARK: - Stunts Tests
    
    func testStuntDifficultyWithFourLevelSkills() {
        // Given
        let teamSize = 20
        let skills = [
            StuntSkill(skillId: "level1", skillName: "Level Stunt 1", tier: .level, participants: 3, isLevelAppropriate: true), // Most
            StuntSkill(skillId: "level2", skillName: "Level Stunt 2", tier: .level, participants: 3, isLevelAppropriate: true), // Most
            StuntSkill(skillId: "level3", skillName: "Level Stunt 3", tier: .level, participants: 3, isLevelAppropriate: true), // Most
            StuntSkill(skillId: "level4", skillName: "Level Stunt 4", tier: .level, participants: 3, isLevelAppropriate: true)  // Most
        ]
        
        // When
        let difficulty = stuntDifficulty(teamSize: teamSize, levelSkillsByMost: skills)
        
        // Then
        XCTAssertEqual(difficulty, .four)
        XCTAssertEqual(difficulty.rawValue, 4.5)
    }
    
    func testStuntDifficultyWithThreeLevelSkills() {
        // Given
        let teamSize = 20
        let skills = [
            StuntSkill(skillId: "level1", skillName: "Level Stunt 1", tier: .level, participants: 3, isLevelAppropriate: true), // Most
            StuntSkill(skillId: "level2", skillName: "Level Stunt 2", tier: .level, participants: 3, isLevelAppropriate: true), // Most
            StuntSkill(skillId: "level3", skillName: "Level Stunt 3", tier: .level, participants: 3, isLevelAppropriate: true)  // Most
        ]
        
        // When
        let difficulty = stuntDifficulty(teamSize: teamSize, levelSkillsByMost: skills)
        
        // Then
        XCTAssertEqual(difficulty, .three)
        XCTAssertEqual(difficulty.rawValue, 4.0)
    }
    
    func testStuntDifficultyWithTwoLevelSkills() {
        // Given
        let teamSize = 20
        let skills = [
            StuntSkill(skillId: "level1", skillName: "Level Stunt 1", tier: .level, participants: 3, isLevelAppropriate: true), // Most
            StuntSkill(skillId: "level2", skillName: "Level Stunt 2", tier: .level, participants: 3, isLevelAppropriate: true)  // Most
        ]
        
        // When
        let difficulty = stuntDifficulty(teamSize: teamSize, levelSkillsByMost: skills)
        
        // Then
        XCTAssertEqual(difficulty, .two)
        XCTAssertEqual(difficulty.rawValue, 3.5)
    }
    
    func testStuntDoDWithEliteSkills() {
        // Given
        let teamSize = 20
        let skills = [
            StuntSkill(skillId: "elite1", skillName: "Elite Stunt 1", tier: .elite, participants: 3, isLevelAppropriate: false), // Most
            StuntSkill(skillId: "elite2", skillName: "Elite Stunt 2", tier: .elite, participants: 3, isLevelAppropriate: false), // Most
            StuntSkill(skillId: "elite3", skillName: "Elite Stunt 3", tier: .elite, participants: 3, isLevelAppropriate: false), // Most
            StuntSkill(skillId: "elite4", skillName: "Elite Stunt 4", tier: .elite, participants: 3, isLevelAppropriate: false)  // Most
        ]
        
        // When
        let dod = stuntDoD(teamSize: teamSize, skills: skills)
        
        // Then
        XCTAssertEqual(dod, 0.8) // 4 elite skills * 0.2 = 0.8
    }
    
    func testStuntDoDWithAdvancedSkills() {
        // Given
        let teamSize = 20
        let skills = [
            StuntSkill(skillId: "advanced1", skillName: "Advanced Stunt 1", tier: .advanced, participants: 3, isLevelAppropriate: false), // Most
            StuntSkill(skillId: "advanced2", skillName: "Advanced Stunt 2", tier: .advanced, participants: 3, isLevelAppropriate: false), // Most
            StuntSkill(skillId: "advanced3", skillName: "Advanced Stunt 3", tier: .advanced, participants: 3, isLevelAppropriate: false), // Most
            StuntSkill(skillId: "advanced4", skillName: "Advanced Stunt 4", tier: .advanced, participants: 3, isLevelAppropriate: false)  // Most
        ]
        
        // When
        let dod = stuntDoD(teamSize: teamSize, skills: skills)
        
        // Then
        XCTAssertEqual(dod, 0.4) // 4 advanced skills * 0.1 = 0.4
    }
    
    func testStuntMaxParticipationWithEliteMax() {
        // Given
        let teamSize = 20
        let skills = [
            StuntSkill(skillId: "elite1", skillName: "Elite Stunt", tier: .elite, participants: 5, isLevelAppropriate: false) // Max
        ]
        
        // When
        let maxParticipation = stuntMaxParticipation(teamSize: teamSize, skills: skills)
        
        // Then
        XCTAssertEqual(maxParticipation, 0.7)
    }
    
    func testStuntMaxParticipationWithAdvancedMax() {
        // Given
        let teamSize = 20
        let skills = [
            StuntSkill(skillId: "advanced1", skillName: "Advanced Stunt", tier: .advanced, participants: 5, isLevelAppropriate: false) // Max
        ]
        
        // When
        let maxParticipation = stuntMaxParticipation(teamSize: teamSize, skills: skills)
        
        // Then
        XCTAssertEqual(maxParticipation, 0.5)
    }
    
    func testScoreStuntsComplete() {
        // Given
        let teamSize = 20
        let skills = [
            StuntSkill(skillId: "level1", skillName: "Level Stunt 1", tier: .level, participants: 3, isLevelAppropriate: true),
            StuntSkill(skillId: "level2", skillName: "Level Stunt 2", tier: .level, participants: 3, isLevelAppropriate: true),
            StuntSkill(skillId: "level3", skillName: "Level Stunt 3", tier: .level, participants: 3, isLevelAppropriate: true),
            StuntSkill(skillId: "level4", skillName: "Level Stunt 4", tier: .level, participants: 3, isLevelAppropriate: true),
            StuntSkill(skillId: "elite1", skillName: "Elite Stunt", tier: .elite, participants: 3, isLevelAppropriate: false),
            StuntSkill(skillId: "elite2", skillName: "Elite Stunt 2", tier: .elite, participants: 5, isLevelAppropriate: false) // Max
        ]
        
        // When
        let result = scoreStunts(teamSize: teamSize, skills: skills)
        
        // Then
        XCTAssertEqual(result.difficulty, .four)
        XCTAssertEqual(result.degreeOfDifficulty, 0.2) // 1 elite skill * 0.2
        XCTAssertEqual(result.maxParticipation, 0.7) // Elite by Max
        XCTAssertEqual(result.categoryScore.difficulty, 4.5)
        XCTAssertEqual(result.categoryScore.degreeOfDifficulty, 0.9) // 0.2 + 0.7
        XCTAssertEqual(result.categoryScore.maxDifficulty, 4.5)
        XCTAssertEqual(result.categoryScore.maxDegreeOfDifficulty, 1.5) // 0.8 + 0.7
    }
    
    // MARK: - Tosses Tests
    
    func testTossDifficultySameSection() {
        // Given
        let teamSize = 20
        let tossSkills = [
            TossSkill(skillId: "toss1", skillName: "Level Toss 1", tier: .level, participants: 2, sectionId: "Section 1", isLevelAppropriate: true), // Majority
            TossSkill(skillId: "toss2", skillName: "Level Toss 2", tier: .level, participants: 2, sectionId: "Section 1", isLevelAppropriate: true)  // Majority
        ]
        
        // When
        let difficulty = tossDifficulty(teamSize: teamSize, tossSkills: tossSkills)
        
        // Then
        XCTAssertEqual(difficulty, .sameSection)
        XCTAssertEqual(difficulty.rawValue, 2.0)
    }
    
    func testTossDifficultyAnywhere() {
        // Given
        let teamSize = 20
        let tossSkills = [
            TossSkill(skillId: "toss1", skillName: "Level Toss 1", tier: .level, participants: 2, sectionId: "Section 1", isLevelAppropriate: true), // Majority
            TossSkill(skillId: "toss2", skillName: "Level Toss 2", tier: .level, participants: 1, sectionId: "Section 2", isLevelAppropriate: true)  // Below majority
        ]
        
        // When
        let difficulty = tossDifficulty(teamSize: teamSize, tossSkills: tossSkills)
        
        // Then
        XCTAssertEqual(difficulty, .anywhere)
        XCTAssertEqual(difficulty.rawValue, 1.5)
    }
    
    func testTossDifficultyNone() {
        // Given
        let teamSize = 20
        let tossSkills = [
            TossSkill(skillId: "toss1", skillName: "Advanced Toss", tier: .advanced, participants: 2, sectionId: "Section 1", isLevelAppropriate: false) // Not level appropriate
        ]
        
        // When
        let difficulty = tossDifficulty(teamSize: teamSize, tossSkills: tossSkills)
        
        // Then
        XCTAssertEqual(difficulty, .none)
        XCTAssertEqual(difficulty.rawValue, 1.0)
    }
    
    func testScoreTossesComplete() {
        // Given
        let teamSize = 20
        let tossSkills = [
            TossSkill(skillId: "toss1", skillName: "Level Toss 1", tier: .level, participants: 2, sectionId: "Section 1", isLevelAppropriate: true),
            TossSkill(skillId: "toss2", skillName: "Level Toss 2", tier: .level, participants: 2, sectionId: "Section 1", isLevelAppropriate: true)
        ]
        
        // When
        let result = scoreTosses(teamSize: teamSize, tossSkills: tossSkills)
        
        // Then
        XCTAssertEqual(result.difficulty, 2.0)
        XCTAssertEqual(result.degreeOfDifficulty, 0.0)
        XCTAssertEqual(result.maxDifficulty, 2.0)
        XCTAssertEqual(result.maxDegreeOfDifficulty, 0.0)
    }
    
    // MARK: - Jumps Tests
    
    func testJumpDifficultyWithConnectedJumps() {
        // Given
        let teamSize = 20
        let jumpSkills = [
            JumpSkill(skillId: "jump1", skillName: "Advanced Jump 1", tier: .advanced, participants: 18, sectionId: "Section 1", isAdvanced: true, isConnected: true, connectionGroup: "Group 1"), // Max
            JumpSkill(skillId: "jump2", skillName: "Advanced Jump 2", tier: .advanced, participants: 18, sectionId: "Section 1", isAdvanced: true, isConnected: true, connectionGroup: "Group 1"), // Max
            JumpSkill(skillId: "jump3", skillName: "Advanced Jump 3", tier: .advanced, participants: 18, sectionId: "Section 1", isAdvanced: true, isConnected: true, connectionGroup: "Group 1")  // Max
        ]
        
        // When
        let difficulty = jumpDifficulty(teamSize: teamSize, jumpSkills: jumpSkills)
        
        // Then
        XCTAssertEqual(difficulty, .max)
        XCTAssertEqual(difficulty.rawValue, 2.0)
    }
    
    func testJumpDifficultyWithMixedJumps() {
        // Given
        let teamSize = 20
        let jumpSkills = [
            JumpSkill(skillId: "jump1", skillName: "Advanced Jump 1", tier: .advanced, participants: 18, sectionId: "Section 1", isAdvanced: true, isConnected: true, connectionGroup: "Group 1"), // Max
            JumpSkill(skillId: "jump2", skillName: "Advanced Jump 2", tier: .advanced, participants: 18, sectionId: "Section 1", isAdvanced: true, isConnected: true, connectionGroup: "Group 1"), // Max
            JumpSkill(skillId: "jump3", skillName: "Advanced Jump 3", tier: .advanced, participants: 18, sectionId: "Section 1", isAdvanced: true, isConnected: false, connectionGroup: nil)  // Max
        ]
        
        // When
        let difficulty = jumpDifficulty(teamSize: teamSize, jumpSkills: jumpSkills)
        
        // Then
        XCTAssertEqual(difficulty, .max)
        XCTAssertEqual(difficulty.rawValue, 2.0)
    }
    
    func testJumpDifficultyWithInsufficientJumps() {
        // Given
        let teamSize = 20
        let jumpSkills = [
            JumpSkill(skillId: "jump1", skillName: "Advanced Jump 1", tier: .advanced, participants: 18, sectionId: "Section 1", isAdvanced: true, isConnected: true, connectionGroup: "Group 1"), // Max
            JumpSkill(skillId: "jump2", skillName: "Advanced Jump 2", tier: .advanced, participants: 18, sectionId: "Section 1", isAdvanced: true, isConnected: true, connectionGroup: "Group 1")  // Max
        ]
        
        // When
        let difficulty = jumpDifficulty(teamSize: teamSize, jumpSkills: jumpSkills)
        
        // Then
        XCTAssertEqual(difficulty, .none)
        XCTAssertEqual(difficulty.rawValue, 0.0)
    }
    
    func testScoreJumpsComplete() {
        // Given
        let teamSize = 20
        let jumpSkills = [
            JumpSkill(skillId: "jump1", skillName: "Advanced Jump 1", tier: .advanced, participants: 18, sectionId: "Section 1", isAdvanced: true, isConnected: true, connectionGroup: "Group 1"),
            JumpSkill(skillId: "jump2", skillName: "Advanced Jump 2", tier: .advanced, participants: 18, sectionId: "Section 1", isAdvanced: true, isConnected: true, connectionGroup: "Group 1"),
            JumpSkill(skillId: "jump3", skillName: "Advanced Jump 3", tier: .advanced, participants: 18, sectionId: "Section 1", isAdvanced: true, isConnected: true, connectionGroup: "Group 1")
        ]
        
        // When
        let result = scoreJumps(teamSize: teamSize, jumpSkills: jumpSkills)
        
        // Then
        XCTAssertEqual(result.difficulty, 2.0)
        XCTAssertEqual(result.degreeOfDifficulty, 0.0)
        XCTAssertEqual(result.maxDifficulty, 2.0)
        XCTAssertEqual(result.maxDegreeOfDifficulty, 0.0)
    }
    
    // MARK: - Pyramid Tests
    
    func testScorePyramidHighRange() {
        // Given
        let teamSize = 20
        let pyramidSkills = ["Pyramid 1", "Pyramid 2", "Pyramid 3", "Pyramid 4", "Pyramid 5"]
        let levelAppropriateCount = 4 // Should trigger high range
        
        // When
        let result = scorePyramid(teamSize: teamSize, pyramidSkills: pyramidSkills, levelAppropriateCount: levelAppropriateCount)
        
        // Then
        XCTAssertGreaterThanOrEqual(result.difficulty, 3.5) // High range minimum
        XCTAssertLessThanOrEqual(result.difficulty, 4.0) // High range maximum
        XCTAssertEqual(result.degreeOfDifficulty, 0.0)
        XCTAssertEqual(result.maxDifficulty, 4.0)
        XCTAssertEqual(result.maxDegreeOfDifficulty, 0.0)
    }
    
    func testScorePyramidMidRange() {
        // Given
        let teamSize = 20
        let pyramidSkills = ["Pyramid 1", "Pyramid 2", "Pyramid 3"]
        let levelAppropriateCount = 2 // Should trigger mid range
        
        // When
        let result = scorePyramid(teamSize: teamSize, pyramidSkills: pyramidSkills, levelAppropriateCount: levelAppropriateCount)
        
        // Then
        XCTAssertGreaterThanOrEqual(result.difficulty, 3.0) // Mid range minimum
        XCTAssertLessThanOrEqual(result.difficulty, 3.5) // Mid range maximum
        XCTAssertEqual(result.degreeOfDifficulty, 0.0)
        XCTAssertEqual(result.maxDifficulty, 4.0)
        XCTAssertEqual(result.maxDegreeOfDifficulty, 0.0)
    }
    
    func testScorePyramidWithMaxSkills() {
        // Given
        let teamSize = 20
        let pyramidSkills = Array(1...30).map { "Pyramid \($0)" } // 30 skills (max)
        let levelAppropriateCount = 4
        
        // When
        let result = scorePyramid(teamSize: teamSize, pyramidSkills: pyramidSkills, levelAppropriateCount: levelAppropriateCount)
        
        // Then
        XCTAssertEqual(result.difficulty, 4.0) // Should be at maximum of high range
        XCTAssertEqual(result.degreeOfDifficulty, 0.0)
        XCTAssertEqual(result.maxDifficulty, 4.0)
        XCTAssertEqual(result.maxDegreeOfDifficulty, 0.0)
    }
    
    // MARK: - Threshold Tests
    
    func testStandingTumblingThresholds() {
        // Test various team sizes
        let testCases: [(Int, Int, Int, Int)] = [
            (5, 5, 6, 10),   // Small team
            (12, 6, 7, 12),  // Medium team
            (20, 9, 10, 18), // Large team
            (30, 11, 12, 22), // Very large team
            (40, 20, 24, 40)  // Extra large team (proportional scaling)
        ]
        
        for (teamSize, expectedMajority, expectedMost, expectedMax) in testCases {
            let thresholds = standingTumblingThresholds(teamSize: teamSize)
            XCTAssertEqual(thresholds.majority, expectedMajority, "Majority threshold for team size \(teamSize)")
            XCTAssertEqual(thresholds.most, expectedMost, "Most threshold for team size \(teamSize)")
            XCTAssertEqual(thresholds.max, expectedMax, "Max threshold for team size \(teamSize)")
        }
    }
    
    func testBuildingQuantityThresholds() {
        // Test various team sizes
        let testCases: [(Int, Int, Int, Int)] = [
            (5, 1, 2, 3),    // Small team
            (12, 2, 3, 4),   // Medium team
            (20, 3, 4, 5),   // Large team
            (30, 4, 5, 6),   // Very large team
            (40, 5, 6, 7)    // Extra large team
        ]
        
        for (teamSize, expectedMajority, expectedMost, expectedMax) in testCases {
            let thresholds = buildingQuantityThresholds(teamSize: teamSize)
            XCTAssertEqual(thresholds.majority, expectedMajority, "Majority threshold for team size \(teamSize)")
            XCTAssertEqual(thresholds.most, expectedMost, "Most threshold for team size \(teamSize)")
            XCTAssertEqual(thresholds.max, expectedMax, "Max threshold for team size \(teamSize)")
        }
    }
    
    // MARK: - CategoryScore Extension Tests
    
    func testCategoryScoreExtensions() {
        // Given
        let score = CategoryScore(
            difficulty: 2.5,
            degreeOfDifficulty: 0.8,
            maxDifficulty: 3.0,
            maxDegreeOfDifficulty: 1.0
        )
        
        // Then
        XCTAssertEqual(score.total, 3.3) // 2.5 + 0.8
        XCTAssertEqual(score.maxTotal, 4.0) // 3.0 + 1.0
        XCTAssertEqual(score.percentage, 82.5) // (3.3 / 4.0) * 100
        XCTAssertFalse(score.isMaximized) // 82.5% < 95%
        XCTAssertFalse(score.needsImprovement) // 82.5% >= 70%
        XCTAssertEqual(score.status, "Good")
    }
    
    func testCategoryScoreMaximized() {
        // Given
        let score = CategoryScore(
            difficulty: 3.0,
            degreeOfDifficulty: 1.0,
            maxDifficulty: 3.0,
            maxDegreeOfDifficulty: 1.0
        )
        
        // Then
        XCTAssertTrue(score.isMaximized) // 100% >= 95%
        XCTAssertFalse(score.needsImprovement) // 100% >= 70%
        XCTAssertEqual(score.status, "Maximized")
    }
    
    func testCategoryScoreNeedsImprovement() {
        // Given
        let score = CategoryScore(
            difficulty: 1.5,
            degreeOfDifficulty: 0.3,
            maxDifficulty: 3.0,
            maxDegreeOfDifficulty: 1.0
        )
        
        // Then
        XCTAssertFalse(score.isMaximized) // 45% < 95%
        XCTAssertTrue(score.needsImprovement) // 45% < 70%
        XCTAssertEqual(score.status, "Needs Improvement")
    }
    
    // MARK: - Performance Tests
    
    func testScoringCalculationsPerformance() {
        // Given
        let teamSize = 20
        let passes = (1...100).map { i in
            StandingPass(skillId: "skill\(i)", skillName: "Skill \(i)", tier: .level, participants: 10, isLevelAppropriate: true)
        }
        
        // When
        measure {
            let _ = scoreStandingTumbling(teamSize: teamSize, countAttemptingLevelPass: 10, passes: passes)
        }
    }
    
    func testThresholdCalculationPerformance() {
        // When
        measure {
            for teamSize in 5...50 {
                let _ = standingTumblingThresholds(teamSize: teamSize)
                let _ = buildingQuantityThresholds(teamSize: teamSize)
            }
        }
    }
}
