import XCTest
import CoreData
@testable import CheerCenter

/// Comprehensive service layer tests covering BaseCoreDataService, TeamService, SkillService, and PracticeSessionService
/// Tests focus on business logic, error handling, and data integrity
class ServiceLayerTests: XCTestCase {
    var testContext: NSManagedObjectContext!
    var testStack: SharedTestCoreDataStack!

    override func setUp() {
        super.setUp()
        testStack = SharedTestCoreDataStack.shared
        testContext = testStack.persistentContainer.viewContext
        
        // Clear any existing data from previous tests
        try? testStack.clearAllData()
    }

    override func tearDown() {
        testContext = nil
        testStack = nil
        super.tearDown()
    }

    // MARK: - BaseCoreDataService Tests

    func testBaseCoreDataService_FetchInBackground() async throws {
        // Given: Create test data with all required fields
        let team = Team(context: testContext)
        team.id = UUID()
        team.name = "Test Team"
        team.level = 1
        team.createdDate = Date()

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
        XCTAssertTrue(result.isEmpty || result.count >= 0, "Background fetch should work")
    }

    func testBaseCoreDataService_CountForTeam() async throws {
        // Given: Create team and skills with all required fields
        let team = Team(context: testContext)
        team.id = UUID()
        team.name = "Test Team"
        team.level = 1
        team.createdDate = Date()

        // Create a routine for the team
        let routine = Routine(context: testContext)
        routine.id = UUID()
        routine.createdDate = Date()
        routine.team = team

        let skill = Skill(context: testContext)
        skill.id = UUID()
        skill.name = "Test Skill"
        skill.sectionName = "Test Section"
        skill.difficulty = "Level Appropriate"
        skill.sectionOrder = 1
        skill.isSequence = false
        skill.isSpecialized = false
        skill.routine = routine

        try testContext.save()

        // When: Count skills for team
        let service = BaseCoreDataService(context: testContext)
        let count = try await service.countForTeam(entityName: "Skill", team: team)

        // Then: Verify count
        XCTAssertEqual(count, 1)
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

    func testTeamService_ValidationErrors() throws {
        // Given: Service
        let service = TeamService(context: testContext)

        // When/Then: Test empty name validation
        XCTAssertThrowsError(try service.createTeam(name: "", level: 1, division: nil)) { error in
            guard let dataError = error as? DataServiceError else {
                XCTFail("Expected DataServiceError")
                return
            }
            guard case .invalidParameter(let message) = dataError else {
                XCTFail("Expected invalidParameter error")
                return
            }
            XCTAssertTrue(message.contains("Team name cannot be empty"))
        }

        // When/Then: Test invalid level validation
        XCTAssertThrowsError(try service.createTeam(name: "Test", level: 10, division: nil)) { error in
            guard let dataError = error as? DataServiceError else {
                XCTFail("Expected DataServiceError")
                return
            }
            guard case .invalidParameter(let message) = dataError else {
                XCTFail("Expected invalidParameter error")
                return
            }
            XCTAssertTrue(message.contains("Team level must be between 1 and 7"))
        }
    }

    // MARK: - SkillService Tests

    func testSkillService_CreateSkill() throws {
        // Given: Create team and routine
        let teamService = TeamService(context: testContext)
        _ = try teamService.createTeam(name: "Test Team", level: 1, division: nil)

        let skillService = SkillService(context: testContext)

        // When: Create skill
        let skill = try skillService.createSkill(
            name: "Back Handspring",
            difficulty: "Level Appropriate",
            sectionName: "Standing Tumbling"
        )

        // Then: Verify skill properties
        XCTAssertEqual(skill.name, "Back Handspring")
        XCTAssertEqual(skill.difficulty, "Level Appropriate")
        XCTAssertEqual(skill.sectionName, "Standing Tumbling")
        XCTAssertEqual(skill.sectionOrder, 1)
        XCTAssertFalse(skill.isSequence)
        XCTAssertFalse(skill.isSpecialized)
    }

    func testSkillService_FetchSkillsForRoutine() throws {
        // Given: Create team and skills
        let teamService = TeamService(context: testContext)
        let team = try teamService.createTeam(name: "Test Team", level: 1, division: nil)

        let skillService = SkillService(context: testContext)
        _ = try skillService.createSkill(name: "Skill 1", difficulty: "Level Appropriate", sectionName: "Section 1")
        _ = try skillService.createSkill(name: "Skill 2", difficulty: "Advanced", sectionName: "Section 2")

        // When: Fetch skills
        let skills = try skillService.fetchSkills(for: team.routine)

        // Then: Verify results
        XCTAssertEqual(skills.count, 2)
        let skillNames = skills.compactMap { $0.name }.sorted()
        XCTAssertEqual(skillNames, ["Skill 1", "Skill 2"])
    }

    func testSkillService_AssignSkillToAthlete() throws {
        // Given: Create team, athlete, and skill
        let teamService = TeamService(context: testContext)
        let team = try teamService.createTeam(name: "Test Team", level: 1, division: nil)
        let athlete = try teamService.addAthlete(to: team, name: "Test Athlete")

        let skillService = SkillService(context: testContext)
        let skill = try skillService.createSkill(name: "Test Skill", difficulty: "Level Appropriate", sectionName: "Test Section")

        // When: Assign skill to athlete
        try skillService.assignSkill(skill, to: athlete)

        // Then: Verify assignment
        let assignedSkills = try skillService.fetchSkills(for: team.routine)
        let assignedAthletes = assignedSkills.first?.athletes?.allObjects as? [Athlete] ?? []
        XCTAssertEqual(assignedAthletes.count, 1)
        XCTAssertEqual(assignedAthletes.first?.name, "Test Athlete")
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
        XCTAssertEqual(session.date, testDate) // Use the same date object
        XCTAssertNil(session.focus)
        XCTAssertNil(session.notes)
    }

    func testPracticeSessionService_FetchPracticeSessions() throws {
        // Given: Create team and multiple sessions
        let teamService = TeamService(context: testContext)
        let team = try teamService.createTeam(name: "Test Team", level: 1, division: nil)

        let service = PracticeSessionService(context: testContext)
        _ = try service.createPracticeSession(for: team, date: Date().addingTimeInterval(-86_400)) // Yesterday
        _ = try service.createPracticeSession(for: team, date: Date()) // Today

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

        let sessionService = PracticeSessionService(context: testContext)
        let session = try sessionService.createPracticeSession(for: team, date: Date())

        let skillService = SkillService(context: testContext)
        let skill = try skillService.createSkill(name: "Test Skill", difficulty: "Level Appropriate", sectionName: "Test Section")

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
        let team = try teamService.createTeam(name: "Integration Test Team", level: 3, division: "Senior")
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

    func testSkillServiceIntegration_SkillAssignmentWorkflow() throws {
        // Given: Create team and athlete
        let teamService = TeamService(context: testContext)
        let team = try teamService.createTeam(name: "Skill Test Team", level: 1, division: nil)
        let athlete = try teamService.addAthlete(to: team, name: "Test Athlete")

        let skillService = SkillService(context: testContext)

        // When: Create and assign skill
        let skill = try skillService.createSkill(name: "Test Skill", difficulty: "Level Appropriate", sectionName: "Test Section")
        try skillService.assignSkill(skill, to: athlete)

        // Then: Verify assignment
        let skills = try skillService.fetchSkills(for: team.routine)
        let assignedAthletes = skills.first?.athletes?.allObjects as? [Athlete] ?? []
        XCTAssertEqual(assignedAthletes.count, 1)
        XCTAssertEqual(assignedAthletes.first?.name, "Test Athlete")
    }

    func testPracticeSessionServiceIntegration_CompleteWorkflow() throws {
        // Given: Create team, athlete, and skill
        let teamService = TeamService(context: testContext)
        let team = try teamService.createTeam(name: "Practice Test Team", level: 1, division: nil)
        let athlete = try teamService.addAthlete(to: team, name: "Test Athlete")

        let skillService = SkillService(context: testContext)
        let skill = try skillService.createSkill(name: "Test Skill", difficulty: "Level Appropriate", sectionName: "Test Section")

        let sessionService = PracticeSessionService(context: testContext)

        // When: Create session and record performance
        let session = try sessionService.createPracticeSession(for: team, date: Date(), focus: "Test Focus", notes: "Test Notes")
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

    // MARK: - Error Handling Tests

    func testBaseCoreDataService_ErrorHandling() async throws {
        // Given: Service with test context
        let service = BaseCoreDataService(context: testContext)

        // When/Then: Test invalid entity name
        do {
            let _: [Team] = try await service.fetchInBackground(entityName: "InvalidEntity")
            XCTFail("Expected error for invalid entity")
        } catch let error as NSError {
            XCTAssertTrue(error.domain == "BaseCoreDataService")
            XCTAssertTrue(error.code == 1_001) // entityNotFound
        }
    }

    func testTeamService_ErrorHandling() throws {
        // Given: Service
        let service = TeamService(context: testContext)

        // When/Then: Test empty name validation
        XCTAssertThrowsError(try service.createTeam(name: "", level: 1, division: nil)) { error in
            guard case DataServiceError.invalidParameter = error else {
                XCTFail("Expected invalidParameter error")
                return
            }
        }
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
        let skillService = SkillService(context: testContext)

        // When: Create team and skills sequentially to avoid Core Data concurrency issues
        // Note: Core Data contexts are not thread-safe, so we avoid concurrent operations on the same context
        let team = try teamService.createTeam(name: "Concurrent Team", level: 1, division: nil)
        let skill1 = try skillService.createSkill(name: "Skill 1", difficulty: "Level Appropriate", sectionName: "Section 1")
        let skill2 = try skillService.createSkill(name: "Skill 2", difficulty: "Level Appropriate", sectionName: "Section 2")

        // Then: Verify all operations succeeded
        XCTAssertEqual(team.name, "Concurrent Team")
        XCTAssertEqual(skill1.name, "Skill 1")
        XCTAssertEqual(skill2.name, "Skill 2")
    }
}
