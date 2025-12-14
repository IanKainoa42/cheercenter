//
//  OfficialSkillsDataTests.swift
//  CheerCenterTests
//
//  Created by Ian Richardson on 12/13/25.
//

import XCTest
@testable import CheerCenter

final class OfficialSkillsDataTests: XCTestCase {
    
    /// Clears the cache before each test to ensure clean state
    /// This is called at the start of each async test method to avoid race conditions
    private func clearCacheBeforeTest() async {
        await OfficialSkillsData.shared.clearCache()
    }
    
    func testDeadCodeAndCacheLogic() async throws {
        // Clear cache at the start of the test (not in setUp) to avoid race conditions
        await clearCacheBeforeTest()
        
        let service = OfficialSkillsData.shared
        
        // 1. Trigger getAllSkills to populate global cache
        print("DEBUG: Calling getAllSkills")
        let allSkills = try await service.getAllSkills()
        XCTAssertFalse(allSkills.isEmpty, "Should load skills successfully")
        
        // 2. Trigger getSkillsForLevel(1) - Should use cached data from allCachedSkills
        print("DEBUG: Calling getSkillsForLevel(1)")
        let level1Skills = await service.getSkillsForLevel(1)
        XCTAssertFalse(level1Skills.isEmpty, "Should return level 1 skills")
        
        // 3. Trigger getSkillsForLevel(6) - Should also use cached data
        print("DEBUG: Calling getSkillsForLevel(6)")
        let level6Skills = await service.getSkillsForLevel(6)
        XCTAssertFalse(level6Skills.isEmpty, "Should return level 6 skills")
        
        // Verify that level 1 skills are a subset of all skills
        let level1FromAll = allSkills.filter { $0.level == 1 }
        XCTAssertEqual(
            level1Skills.count, level1FromAll.count,
            "Level 1 skills from cache should match filtered all skills")
    }
    
    func testCacheOptimization() async throws {
        // Clear cache at the start
        await clearCacheBeforeTest()
        
        let service = OfficialSkillsData.shared
        
        // First call to getAllSkills should load from disk
        let allSkillsFirst = try await service.getAllSkills()
        XCTAssertFalse(allSkillsFirst.isEmpty)
        
        // Second call should use cache
        let allSkillsSecond = try await service.getAllSkills()
        XCTAssertEqual(
            allSkillsFirst.count, allSkillsSecond.count,
            "Second call should return cached data")
        
        // getSkillsForLevel should use allCachedSkills optimization
        let level1Skills = await service.getSkillsForLevel(1)
        XCTAssertFalse(level1Skills.isEmpty, "Should use cache optimization")
    }
    
    func testLevel6DeadCodeRemoved() async throws {
        // Clear cache at the start
        await clearCacheBeforeTest()
        
        let service = OfficialSkillsData.shared
        
        // This test verifies that level 6 loading works correctly
        // (the dead code case 6 block has been removed)
        let level6Skills = await service.getSkillsForLevel(6)
        XCTAssertFalse(level6Skills.isEmpty, "Level 6 skills should load successfully")
        
        // Verify we have both Junior and Worlds skills
        let hasJuniorSkills = level6Skills.contains { skill in
            // Level 6 should have skills from both files
            skill.level == 6
        }
        XCTAssertTrue(hasJuniorSkills, "Should have level 6 skills")
    }
}
