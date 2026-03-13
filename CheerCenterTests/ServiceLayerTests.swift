import CoreData
import XCTest

@testable import CheerCenter

/// Comprehensive service layer tests covering BaseCoreDataService, TeamService, SkillService, and PracticeSessionService
/// Tests focus on business logic, error handling, and data integrity
@MainActor
class ServiceLayerTests: XCTestCase {
    var testContext: NSManagedObjectContext!
    var testStack: SharedTestCoreDataStack!

    override func setUp() {
        super.setUp()
        testStack = SharedTestCoreDataStack.shared
        testContext = testStack.managedObjectContext

        // Clear any existing data from previous tests
        try? testStack.clearAllData()
    }

    override func tearDown() {
        testContext?.reset()
        try? testStack.clearAllData()
        testContext = nil
        super.tearDown()
    }

    // MARK: - BaseCoreDataService Tests

    func testBaseCoreDataService_FetchInBackground() async throws {
        // Given: Create test data with all required fields
        _ = testStack.createTestTeam(name: "Test Team", level: 1)
        try testContext.save()

        // When: Fetch in background
        let service = BaseCoreDataService(context: testContext)
        let teams: [Team] = try await service.fetchInBackground(entityName: "Team")

        // Then: Verify results
        XCTAssertEqual(teams.count, 1)
        XCTAssertEqual(teams.first?.name, "Test Team")
    }

    func testBaseCoreDataService_BackgroundContextCreation() async throws {
        // Given: Service with main context
        let service = BaseCoreDataService(context: testContext)

        // When: Create background context
        let result = try await service.fetchInBackground(entityName: "Team")

        // Then: Verify background operation works
        XCTAssertTrue(result.isEmpty, "Background fetch should work")
    }

    func testBaseCoreDataService_CountForTeam() async throws {
        // Given: Create team and skills with all required fields
        let team = testStack.createTestTeam(name: "Test Team", level: 1)
        let routine = testStack.createTestRoutine(team: team)
        _ = testStack.createTestSkill(name: "Test Skill", routine: routine)

        try testContext.save()

        // When: Count skills for team
        let service = BaseCoreDataService(context: testContext)
        let count = try await service.countForTeam(entityName: "Skill", team: team)

        // Then: Verify count
        XCTAssertEqual(count, 1)
    }

    func testBaseCoreDataService_FetchWithPredicate() async throws {
        // Given
        let team1 = testStack.createTestTeam(name: "Team 1")
        let team2 = testStack.createTestTeam(name: "Team 2")
        _ = testStack.createTestAthlete(name: "Athlete 1", team: team1)
        _ = testStack.createTestAthlete(name: "Athlete 2", team: team2)
        try testContext.save()

        // When
        let predicate = NSPredicate(format: "team.name == %@", "Team 1")
        let service = BaseCoreDataService(context: testContext)
        let athletes: [Athlete] = try await service.fetch(
            entityName: "Athlete", predicate: predicate)

        // Then
        XCTAssertEqual(athletes.count, 1)
        XCTAssertEqual(athletes.first?.name, "Athlete 1")
    }

    func testBaseCoreDataService_FetchWithSortDescriptors() async throws {
        // Given
        let team = testStack.createTestTeam()
        _ = testStack.createTestAthlete(name: "Charlie", team: team)
        _ = testStack.createTestAthlete(name: "Alice", team: team)
        _ = testStack.createTestAthlete(name: "Bob", team: team)
        try testContext.save()

        // When
        let sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
        let service = BaseCoreDataService(context: testContext)
        let athletes: [Athlete] = try await service.fetch(
            entityName: "Athlete", sortDescriptors: sortDescriptors)

        // Then
        XCTAssertEqual(athletes.count, 3)
        XCTAssertEqual(athletes[0].name, "Alice")
        XCTAssertEqual(athletes[1].name, "Bob")
        XCTAssertEqual(athletes[2].name, "Charlie")
    }

    // MARK: - TeamService Tests

    func testTeamService_CreateTeam() throws {
        // Given: Service with test context
        let service = TeamService(context: testContext)

        // When: Create team
        let team = try service.createTeam(name: "Test Team", level: 2, division: "Senior")

        // Then: Verify team properties
        XCTAssertEqual(team.name, "Test Team")
        XCTAssertEqual(team.level, 2)
        XCTAssertEqual(team.division, "Senior")
        XCTAssertNotNil(team.id)
        XCTAssertNotNil(team.createdDate)
    }

    func testTeamService_CreateTeamWithConfiguredAthleteCount() throws {
        let service = TeamService(context: testContext)

        let team = try service.createTeam(
            name: "Quick Team",
            level: 2,
            division: "Senior",
            configuredAthleteCount: 20
        )

        XCTAssertEqual(team.configuredAthleteCount, 20)
        XCTAssertEqual(team.effectiveAthleteCount, 20)
        XCTAssertEqual(team.rosteredAthleteCount, 0)
    }

    func testTeamSizing_WhenRosteredAthletesExist_UsesLargerConfiguredOrRosteredCount() throws {
        let team = testStack.createTestTeam(name: "Hybrid Team", level: 3)
        team.configuredAthleteCount = 12
        _ = testStack.createTestAthlete(name: "Athlete 1", team: team)
        _ = testStack.createTestAthlete(name: "Athlete 2", team: team)
        _ = testStack.createTestAthlete(name: "Athlete 3", team: team)
        try testContext.save()

        XCTAssertEqual(team.rosteredAthleteCount, 3)
        XCTAssertEqual(team.effectiveAthleteCount, 12)
        XCTAssertEqual(team.unfilledAthleteSlots, 9)

        team.configuredAthleteCount = 2

        XCTAssertEqual(team.effectiveAthleteCount, 3)
        XCTAssertEqual(team.unfilledAthleteSlots, 0)
    }

    func testTeamService_FetchTeams() throws {
        // Given: Create multiple teams
        let service = TeamService(context: testContext)

        _ = try service.createTeam(name: "Team A", level: 1, division: "Junior")
        _ = try service.createTeam(name: "Team B", level: 2, division: "Senior")

        // When: Fetch teams
        let teams = try service.fetchTeams()

        // Then: Verify results
        XCTAssertEqual(teams.count, 2)
        let teamNames = teams.compactMap { $0.name }.sorted()
        XCTAssertEqual(teamNames, ["Team A", "Team B"])
    }

    func testTeamService_UpdateTeam() throws {
        // Given: Create and save team
        let service = TeamService(context: testContext)
        let team = try service.createTeam(name: "Original Name", level: 1, division: "Junior")

        // When: Update team
        try service.updateTeam(team, name: "Updated Name", level: 3, division: "Senior")

        // Then: Verify updates
        XCTAssertEqual(team.name, "Updated Name")
        XCTAssertEqual(team.level, 3)
        XCTAssertEqual(team.division, "Senior")
    }

    func testTeamService_AddAthlete() throws {
        // Given: Create team
        let service = TeamService(context: testContext)
        let team = try service.createTeam(name: "Test Team", level: 1, division: nil)

        // When: Add athlete
        let athlete = try service.addAthlete(to: team, name: "Test Athlete")

        // Then: Verify athlete
        XCTAssertEqual(athlete.name, "Test Athlete")
        XCTAssertEqual(athlete.team, team)
        XCTAssertNotNil(athlete.id)
    }

    func testTeamService_DeleteTeam() throws {
        // Given: A created team
        let service = TeamService(context: testContext)
        let team = try service.createTeam(name: "To Be Deleted", level: 1, division: nil)
        let teamId = try XCTUnwrap(team.id)

        // When: The team is deleted
        try service.deleteTeam(team)

        // Then: The team should no longer exist in the context
        let request = NSFetchRequest<Team>(entityName: "Team")
        request.predicate = NSPredicate(format: "id == %@", teamId as CVarArg)
        let results = try testContext.fetch(request)
        XCTAssertTrue(results.isEmpty, "Team should be deleted from the context.")
    }

    func testTeamService_RemoveAthlete() throws {
        // Given: A team with an athlete
        let service = TeamService(context: testContext)
        let team = try service.createTeam(name: "Test Team", level: 1, division: nil)
        let athlete = try service.addAthlete(to: team, name: "Test Athlete")

        // When: The athlete is removed
        try service.removeAthlete(athlete, from: team)

        // Then: The team should have no athletes
        // Then: The team should have no athletes
        XCTAssertEqual(team.athletes?.count ?? 0, 0, "Athlete should be removed from the team.")
    }

    // MARK: - SkillManagementService Tests
    // Note: Old SkillService was removed in Phase 2B refactoring
    // Tests updated to use SkillManagementService with new API

    func testSkillManagementService_AddSkill() throws {
        // Given: Create team with routine
        let teamService = TeamService(context: testContext)
        let team = try teamService.createTeam(name: "Test Team", level: 1, division: nil)
        guard let routine = team.routine else {
            XCTFail("Team should have a routine")
            return
        }

        let skillService = SkillManagementService(context: testContext)

        // When: Add skill to routine
        let skill = skillService.addSkill(
            to: routine,
            name: "Back Handspring",
            difficulty: "Level Appropriate",
            sectionName: "Standing Tumbling",
            sectionNumber: 1
        )

        // Then: Verify skill properties
        XCTAssertNotNil(skill)
        XCTAssertEqual(skill?.name, "Back Handspring")
        XCTAssertEqual(skill?.difficulty, "Level Appropriate")
        XCTAssertEqual(skill?.sectionName, "Standing Tumbling")
    }

    func testStuntGroupViewModel_SetAssignedGroupCount_CreatesPlaceholderGroupsAndAthletes() async throws {
        let teamService = TeamService(context: testContext)
        let team = try teamService.createTeam(
            name: "Quick Assign Team",
            level: 2,
            division: "Senior",
            configuredAthleteCount: 12
        )
        let routine = try XCTUnwrap(team.routine)

        let skillService = SkillManagementService(context: testContext)
        let skill = try XCTUnwrap(
            skillService.addSkill(
                to: routine,
                name: "Basket Toss",
                difficulty: "Level Appropriate",
                sectionName: "Tosses",
                sectionNumber: 1
            )
        )

        let stuntGroupViewModel = StuntGroupViewModel(
            coreDataService: BaseCoreDataService(context: testContext)
        )

        try await stuntGroupViewModel.setAssignedGroupCount(for: skill, team: team, count: 2)
        testContext.refreshAllObjects()

        let assignedGroups = skill.stuntGroups?.allObjects as? [StuntGroup] ?? []
        let rosteredAthletes = team.athletes?.allObjects as? [Athlete] ?? []

        XCTAssertEqual(assignedGroups.count, 2)
        XCTAssertEqual(rosteredAthletes.count, 8)
        XCTAssertEqual(Set(rosteredAthletes.compactMap(\.name)).count, 8)

        for group in assignedGroups {
            XCTAssertNotNil(group.flyer)
            XCTAssertNotNil(group.spotter)
            XCTAssertNotNil(group.mainBase)
            XCTAssertNotNil(group.sideBase)
        }
    }

    func testSkillManagementService_GetSkillsForRoutine() throws {
        // Given: Create team and skills
        let teamService = TeamService(context: testContext)
        let team = try teamService.createTeam(name: "Test Team", level: 1, division: nil)
        guard let routine = team.routine else {
            XCTFail("Team should have a routine")
            return
        }

        let skillService = SkillManagementService(context: testContext)
        _ = skillService.addSkill(
            to: routine, name: "Skill 1", difficulty: "Level Appropriate", sectionName: "Section 1",
            sectionNumber: 1)
        _ = skillService.addSkill(
            to: routine, name: "Skill 2", difficulty: "Advanced", sectionName: "Section 2",
            sectionNumber: 2)

        // When: Get skills
        let skills = skillService.getSkills(for: routine)

        // Then: Verify results
        XCTAssertEqual(skills.count, 2)
        let skillNames = skills.compactMap { $0.name }.sorted()
        XCTAssertEqual(skillNames, ["Skill 1", "Skill 2"])
    }

    func testSkillManagementService_DeleteSkill() throws {
        // Given: Create team and skill
        let teamService = TeamService(context: testContext)
        let team = try teamService.createTeam(name: "Test Team", level: 1, division: nil)
        guard let routine = team.routine else {
            XCTFail("Team should have a routine")
            return
        }

        let skillService = SkillManagementService(context: testContext)
        guard
            let skill = skillService.addSkill(
                to: routine, name: "Test Skill", difficulty: "Level Appropriate",
                sectionName: "Test Section", sectionNumber: 1)
        else {
            XCTFail("Skill should be created")
            return
        }

        // When: Delete skill
        skillService.deleteSkill(skill)

        // Then: Verify deletion
        let skills = skillService.getSkills(for: routine)
        XCTAssertEqual(skills.count, 0)
    }

    // MARK: - PracticeSessionService Tests

    func testPracticeSessionService_CreatePracticeSession() throws {
        // Given: Create team
        let teamService = TeamService(context: testContext)
        let team = try teamService.createTeam(name: "Test Team", level: 1, division: nil)

        let service = PracticeSessionService(context: testContext)
        let testDate = Date()

        // When: Create practice session
        let session = try service.createPracticeSession(for: team, date: testDate)

        // Then: Verify session
        XCTAssertNotNil(session.id)
        XCTAssertEqual(session.team, team)
        XCTAssertEqual(session.date, testDate)  // Use the same date object
        XCTAssertNil(session.focus)
        XCTAssertNil(session.notes)
    }

    func testPracticeSessionService_FetchPracticeSessions() throws {
        // Given: Create team and multiple sessions
        let teamService = TeamService(context: testContext)
        let team = try teamService.createTeam(name: "Test Team", level: 1, division: nil)

        let service = PracticeSessionService(context: testContext)
        _ = try service.createPracticeSession(for: team, date: Date().addingTimeInterval(-86_400))  // Yesterday
        _ = try service.createPracticeSession(for: team, date: Date())  // Today

        // When: Fetch sessions
        let sessions = try service.fetchPracticeSessions(for: team)

        // Then: Verify results
        XCTAssertEqual(sessions.count, 2)
        // Should be sorted by date descending (newest first)
        if let date1 = sessions[0].date, let date2 = sessions[1].date {
            XCTAssertTrue(date1 > date2)
        }
    }

    func testPracticeSessionService_RecordPerformance() throws {
        // Given: Create team, session, skill, and athlete
        let teamService = TeamService(context: testContext)
        let team = try teamService.createTeam(name: "Test Team", level: 1, division: nil)
        let athlete = try teamService.addAthlete(to: team, name: "Test Athlete")
        guard let routine = team.routine else {
            XCTFail("No routine")
            return
        }

        let sessionService = PracticeSessionService(context: testContext)
        let session = try sessionService.createPracticeSession(for: team, date: Date())

        let skillService = SkillManagementService(context: testContext)
        guard
            let skill = skillService.addSkill(
                to: routine, name: "Test Skill", difficulty: "Level Appropriate",
                sectionName: "Test Section", sectionNumber: 1)
        else {
            XCTFail("No skill")
            return
        }

        // When: Record performance
        let performance = try sessionService.recordPerformance(
            session: session,
            skill: skill,
            athlete: athlete,
            status: "Hit",
            deduction: 0.0,
            notes: "Perfect execution"
        )

        // Then: Verify performance
        XCTAssertNotNil(performance.id)
        XCTAssertEqual(performance.status, "Hit")
        XCTAssertEqual(performance.deductionValue, 0.0)
        XCTAssertEqual(performance.notes, "Perfect execution")
        XCTAssertEqual(performance.skill, skill)
        XCTAssertEqual(performance.athlete, athlete)
        XCTAssertEqual(performance.session, session)
    }

    // MARK: - Integration Tests

    func testTeamServiceIntegration_FullTeamWorkflow() throws {
        // Given: Service
        let teamService = TeamService(context: testContext)

        // When: Create team with athletes
        let team = try teamService.createTeam(
            name: "Integration Test Team", level: 3, division: "Senior")
        _ = try teamService.addAthlete(to: team, name: "Athlete 1")
        _ = try teamService.addAthlete(to: team, name: "Athlete 2")

        // Then: Verify team and athletes
        XCTAssertEqual(team.name, "Integration Test Team")
        XCTAssertEqual(team.level, 3)
        XCTAssertEqual(team.athletes?.count, 2)

        // When: Update team
        try teamService.updateTeam(team, name: "Updated Team", level: 4, division: "Junior")

        // Then: Verify updates
        XCTAssertEqual(team.name, "Updated Team")
        XCTAssertEqual(team.level, 4)
        XCTAssertEqual(team.division, "Junior")
    }

    func testSkillServiceIntegration_SkillWorkflow() throws {
        // Given: Create team
        let teamService = TeamService(context: testContext)
        let team = try teamService.createTeam(name: "Skill Test Team", level: 1, division: nil)
        guard let routine = team.routine else {
            XCTFail("No routine")
            return
        }

        let skillService = SkillManagementService(context: testContext)

        // When: Create skill
        guard
            let _ = skillService.addSkill(
                to: routine, name: "Test Skill", difficulty: "Level Appropriate",
                sectionName: "Test Section", sectionNumber: 1)
        else {
            XCTFail("Skill not created")
            return
        }

        // Then: Verify skill exists
        let skills = skillService.getSkills(for: routine)
        XCTAssertEqual(skills.count, 1)
        XCTAssertEqual(skills.first?.name, "Test Skill")
    }

    func testPracticeSessionServiceIntegration_CompleteWorkflow() throws {
        // Given: Create team, athlete, and skill
        let teamService = TeamService(context: testContext)
        let team = try teamService.createTeam(name: "Practice Test Team", level: 1, division: nil)
        let athlete = try teamService.addAthlete(to: team, name: "Test Athlete")
        guard let routine = team.routine else {
            XCTFail("No routine")
            return
        }

        let skillService = SkillManagementService(context: testContext)
        guard
            let skill = skillService.addSkill(
                to: routine, name: "Test Skill", difficulty: "Level Appropriate",
                sectionName: "Test Section", sectionNumber: 1)
        else {
            XCTFail("No skill")
            return
        }

        let sessionService = PracticeSessionService(context: testContext)

        // When: Create session and record performance
        let session = try sessionService.createPracticeSession(
            for: team, date: Date(), focus: "Test Focus", notes: "Test Notes")
        _ = try sessionService.recordPerformance(
            session: session,
            skill: skill,
            athlete: athlete,
            status: "Hit",
            deduction: 0.0,
            notes: "Great performance"
        )

        // Then: Verify complete workflow
        let sessions = try sessionService.fetchPracticeSessions(for: team)
        XCTAssertEqual(sessions.count, 1)
        XCTAssertEqual(sessions.first?.focus, "Test Focus")
        XCTAssertEqual(sessions.first?.notes, "Test Notes")

        let performances = sessions.first?.performances?.allObjects as? [SkillPerformance] ?? []
        XCTAssertEqual(performances.count, 1)
        XCTAssertEqual(performances.first?.status, "Hit")
        XCTAssertEqual(performances.first?.notes, "Great performance")
    }

    // MARK: - Performance Tests

    func testServiceLayerPerformance_MultipleOperations() throws {
        // Given: Service
        let teamService = TeamService(context: testContext)

        // When: Perform multiple operations
        let startTime = Date()

        for i in 0..<100 {
            _ = try teamService.createTeam(name: "Team \(i)", level: 1, division: nil)
        }

        let endTime = Date()
        let duration = endTime.timeIntervalSince(startTime)

        // Then: Verify performance (should complete in reasonable time)
        XCTAssertLessThan(duration, 5.0, "Creating 100 teams took too long")
    }

    // MARK: - Concurrency Tests

    func testServiceLayerConcurrency_MultipleServices() async throws {
        // Given: Multiple services
        let teamService = TeamService(context: testContext)
        let team = try teamService.createTeam(name: "Concurrent Team", level: 1, division: nil)
        guard let routine = team.routine else {
            XCTFail("No routine")
            return
        }

        let skillService = SkillManagementService(context: testContext)

        // When: Create skills sequentially
        let skill1 = skillService.addSkill(
            to: routine, name: "Skill 1", difficulty: "Level Appropriate", sectionName: "Section 1",
            sectionNumber: 1)
        let skill2 = skillService.addSkill(
            to: routine, name: "Skill 2", difficulty: "Level Appropriate", sectionName: "Section 2",
            sectionNumber: 2)

        // Then: Verify all operations succeeded
        XCTAssertEqual(team.name, "Concurrent Team")
        XCTAssertEqual(skill1?.name, "Skill 1")
        XCTAssertEqual(skill2?.name, "Skill 2")
    }
}
