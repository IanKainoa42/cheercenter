//
//  AthleteSkillAssignmentServiceTests.swift
//  CheerCenterTests
//
//  Created by Ian Richardson on 1/21/26.
//

import CoreData
import XCTest

@testable import CheerCenter

/// Tests for AthleteSkillAssignmentService covering skill assignment loading and statistics
@MainActor
final class AthleteSkillAssignmentServiceTests: XCTestCase {

    var testContext: NSManagedObjectContext!
    var testStack: SharedTestCoreDataStack!
    var sut: AthleteSkillAssignmentService!
    var team: Team!
    var routine: Routine!
    var athlete: Athlete!

    override func setUp() {
        super.setUp()
        testStack = SharedTestCoreDataStack.shared
        testContext = testStack.managedObjectContext
        try? testStack.clearAllData()

        // Create test data
        team = testStack.createTestTeam(name: "Test Team")
        routine = testStack.createTestRoutine(team: team)
        athlete = testStack.createTestAthlete(name: "Test Athlete", team: team)
        try? testContext.save()

        sut = AthleteSkillAssignmentService(context: testContext)
    }

    override func tearDown() {
        testContext?.reset()
        try? testStack.clearAllData()
        sut = nil
        team = nil
        routine = nil
        athlete = nil
        testContext = nil
        super.tearDown()
    }

    // MARK: - Set Team Tests

    func test_GivenValidTeam_WhenSettingTeam_ThenServiceAcceptsTeam() {
        // When
        sut.setTeam(team)

        // Then - No error should occur, and the service should be ready
        // We verify by checking that subsequent operations work
        let assignments = sut.getSkillAssignments(for: athlete)
        XCTAssertNotNil(assignments)
    }

    // MARK: - Skill Assignment Loading Tests

    func test_GivenAthleteWithNoSkills_WhenGettingAssignments_ThenReturnsEmpty() {
        // Given
        sut.setTeam(team)

        // When
        let assignments = sut.getSkillAssignments(for: athlete)

        // Then
        XCTAssertTrue(assignments.isEmpty)
    }

    func test_GivenAthleteWithSkills_WhenGettingAssignments_ThenReturnsSkillAssignments() async throws {
        // Given
        let skill1 = testStack.createTestSkill(name: "Back Handspring", routine: routine, sectionOrder: 1)
        skill1.sectionName = "Standing Tumbling"
        skill1.difficulty = "Level Appropriate"

        let skill2 = testStack.createTestSkill(name: "Round Off", routine: routine, sectionOrder: 2)
        skill2.sectionName = "Running Tumbling"
        skill2.difficulty = "Advanced Level Appropriate"

        // Assign skills to athlete
        athlete.addToSkills(skill1)
        athlete.addToSkills(skill2)
        try testContext.save()

        sut.setTeam(team)

        // Wait for async loading to complete
        try await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds

        // When
        let assignments = sut.getSkillAssignments(for: athlete)

        // Then
        XCTAssertEqual(assignments.count, 2)
    }

    // MARK: - Skill Stats Tests

    func test_GivenAthleteWithNoSkills_WhenGettingStats_ThenReturnsEmptyStats() {
        // Given
        sut.setTeam(team)

        // When
        let stats = sut.getSkillAssignmentStats(for: athlete)

        // Then
        XCTAssertEqual(stats.totalSkills, 0)
        XCTAssertTrue(stats.sections.isEmpty)
        XCTAssertEqual(stats.sequenceSkills, 0)
    }

    func test_GivenAthleteWithMixedSkills_WhenGettingStats_ThenReturnsCorrectCounts() async throws {
        // Given
        let skill1 = testStack.createTestSkill(name: "Skill 1", routine: routine, sectionOrder: 1)
        skill1.sectionName = "Tumbling"
        skill1.isSequence = false

        let skill2 = testStack.createTestSkill(name: "Skill 2", routine: routine, sectionOrder: 2)
        skill2.sectionName = "Stunts"
        skill2.isSequence = true

        let skill3 = testStack.createTestSkill(name: "Skill 3", routine: routine, sectionOrder: 3)
        skill3.sectionName = "Tumbling"
        skill3.isSequence = false

        athlete.addToSkills(skill1)
        athlete.addToSkills(skill2)
        athlete.addToSkills(skill3)
        try testContext.save()

        sut.setTeam(team)

        // Wait for async loading
        try await Task.sleep(nanoseconds: 500_000_000)

        // When
        let stats = sut.getSkillAssignmentStats(for: athlete)

        // Then
        XCTAssertEqual(stats.totalSkills, 3)
        XCTAssertEqual(stats.sequenceSkills, 1)
        XCTAssertTrue(stats.sections.contains("Tumbling"))
        XCTAssertTrue(stats.sections.contains("Stunts"))
    }

    // MARK: - Workload Intensity Tests

    func test_GivenAthleteWithNoSkills_WhenGettingWorkloadIntensity_ThenReturnsZero() {
        // Given
        sut.setTeam(team)

        // When
        let intensity = sut.getWorkloadIntensity(for: athlete)

        // Then
        XCTAssertEqual(intensity, 0.0)
    }

    func test_GivenAthleteWithFewSkills_WhenGettingWorkloadIntensity_ThenReturnsLowValue() async throws {
        // Given - Add 5 skills (max reasonable is 15, so 5/15 = 0.33)
        for i in 1...5 {
            let skill = testStack.createTestSkill(name: "Skill \(i)", routine: routine, sectionOrder: Int16(i))
            athlete.addToSkills(skill)
        }
        try testContext.save()

        sut.setTeam(team)
        try await Task.sleep(nanoseconds: 500_000_000)

        // When
        let intensity = sut.getWorkloadIntensity(for: athlete)

        // Then
        XCTAssertEqual(intensity, 5.0 / 15.0, accuracy: 0.01)
    }

    func test_GivenAthleteWithManySkills_WhenGettingWorkloadIntensity_ThenCapsAtOne() async throws {
        // Given - Add 20 skills (more than max reasonable of 15)
        for i in 1...20 {
            let skill = testStack.createTestSkill(name: "Skill \(i)", routine: routine, sectionOrder: Int16(i))
            athlete.addToSkills(skill)
        }
        try testContext.save()

        sut.setTeam(team)
        try await Task.sleep(nanoseconds: 500_000_000)

        // When
        let intensity = sut.getWorkloadIntensity(for: athlete)

        // Then - Should be capped at 1.0
        XCTAssertEqual(intensity, 1.0)
    }

    // MARK: - Category Tests

    func test_GivenAthleteWithNullId_WhenGettingAssignments_ThenReturnsEmpty() {
        // Given - Create athlete without saving (no permanent ID)
        let tempAthlete = Athlete(context: testContext)
        tempAthlete.name = "Temp Athlete"
        tempAthlete.team = team
        // Note: id is not set

        sut.setTeam(team)

        // When
        let assignments = sut.getSkillAssignments(for: tempAthlete)

        // Then
        XCTAssertTrue(assignments.isEmpty)
    }

    func test_GivenMultipleAthletes_WhenGettingAssignments_ThenReturnsCorrectAssignmentsPerAthlete() async throws {
        // Given
        let athlete2 = testStack.createTestAthlete(name: "Athlete 2", team: team)

        let skill1 = testStack.createTestSkill(name: "Skill for Athlete 1", routine: routine, sectionOrder: 1)
        let skill2 = testStack.createTestSkill(name: "Skill for Athlete 2", routine: routine, sectionOrder: 2)
        let skill3 = testStack.createTestSkill(name: "Shared Skill", routine: routine, sectionOrder: 3)

        athlete.addToSkills(skill1)
        athlete.addToSkills(skill3)
        athlete2.addToSkills(skill2)
        athlete2.addToSkills(skill3)

        try testContext.save()

        sut.setTeam(team)
        try await Task.sleep(nanoseconds: 500_000_000)

        // When
        let assignments1 = sut.getSkillAssignments(for: athlete)
        let assignments2 = sut.getSkillAssignments(for: athlete2)

        // Then
        XCTAssertEqual(assignments1.count, 2)
        XCTAssertEqual(assignments2.count, 2)

        let names1 = Set(assignments1.map { $0.skillName })
        let names2 = Set(assignments2.map { $0.skillName })

        XCTAssertTrue(names1.contains("Skill for Athlete 1"))
        XCTAssertTrue(names1.contains("Shared Skill"))
        XCTAssertTrue(names2.contains("Skill for Athlete 2"))
        XCTAssertTrue(names2.contains("Shared Skill"))
    }

    // MARK: - Skill Count By Category Tests

    func test_GivenAthleteWithCategorizedSkills_WhenGettingCountByCategory_ThenReturnsCorrectCounts() throws {
        // Given
        // Create categories
        let stuntCategory = SkillCategory(context: testContext)
        stuntCategory.id = UUID()
        stuntCategory.name = "Stunt"
        stuntCategory.displayOrder = 1

        let tumblingCategory = SkillCategory(context: testContext)
        tumblingCategory.id = UUID()
        tumblingCategory.name = "Tumbling"
        tumblingCategory.displayOrder = 2

        // Create skills with categories
        let stuntSkill1 = testStack.createTestSkill(name: "Stunt Skill 1", routine: routine, sectionOrder: 1)
        stuntSkill1.category = stuntCategory

        let stuntSkill2 = testStack.createTestSkill(name: "Stunt Skill 2", routine: routine, sectionOrder: 2)
        stuntSkill2.category = stuntCategory

        let tumblingSkill = testStack.createTestSkill(name: "Tumbling Skill", routine: routine, sectionOrder: 3)
        tumblingSkill.category = tumblingCategory

        athlete.addToSkills(stuntSkill1)
        athlete.addToSkills(stuntSkill2)
        athlete.addToSkills(tumblingSkill)

        try testContext.save()

        sut.setTeam(team)

        // When
        let counts = sut.getSkillCountByCategory(for: athlete)

        // Then
        XCTAssertEqual(counts["Stunt"], 2)
        XCTAssertEqual(counts["Tumbling"], 1)
    }

    func test_GivenAthleteWithUncategorizedSkills_WhenGettingCountByCategory_ThenSkillsNotCounted() throws {
        // Given
        let skill = testStack.createTestSkill(name: "Uncategorized Skill", routine: routine, sectionOrder: 1)
        // No category set
        athlete.addToSkills(skill)
        try testContext.save()

        sut.setTeam(team)

        // When
        let counts = sut.getSkillCountByCategory(for: athlete)

        // Then - Uncategorized skills should not appear in counts
        XCTAssertTrue(counts.isEmpty)
    }
}
