// swiftlint:disable force_try force_unwrapping force_cast
import CoreData
import XCTest

@testable import CheerCenter

/// Comprehensive tests for all service protocol conformance and functionality
@MainActor
final class ServiceProtocolConformanceTests: XCTestCase {
    var context: NSManagedObjectContext!
    var teamService: TeamService!
    var skillService: SkillManagementService!
    var practiceSessionService: PracticeSessionService!
    var analyticsService: AnalyticsService!
    var scoringService: ScoringService!

    override func setUp() {
        super.setUp()

        // Use shared Core Data stack to prevent model conflicts
        context = SharedTestCoreDataStack.shared.managedObjectContext

        // Ensure we have a valid coordinator
        guard context.persistentStoreCoordinator != nil else {
            XCTFail("No persistent store coordinator available")
            return
        }

        // Clear any existing test data
        try? SharedTestCoreDataStack.shared.clearAllData()

        // Initialize all services
        teamService = TeamService(context: context)
        skillService = SkillManagementService(context: context)
        practiceSessionService = PracticeSessionService(context: context)
        analyticsService = AnalyticsService(context: context)
        scoringService = ScoringService(context: context)
    }

    override func tearDown() {
        context = nil
        teamService = nil
        skillService = nil
        practiceSessionService = nil
        analyticsService = nil
        scoringService = nil
        super.tearDown()
        context?.reset()
    }

    // MARK: - DataServiceProtocol Conformance Tests

    func testDataServiceProtocolConformance() {
        XCTAssertNotNil(teamService, "TeamService should not be nil")
        XCTAssertNotNil(skillService, "SkillManagementService should not be nil")
        XCTAssertNotNil(practiceSessionService, "PracticeSessionService should not be nil")
        XCTAssertNotNil(analyticsService, "AnalyticsService should not be nil")
        XCTAssertNotNil(scoringService, "ScoringService should not be nil")
    }

    func testContextProperty() async {
        XCTAssertEqual(teamService.context, context, "TeamService context should be properly set")
        XCTAssertEqual(skillService.context, context, "SkillManagementService context should be properly set")
        XCTAssertEqual(
            practiceSessionService.context, context,
            "PracticeSessionService context should be properly set")
        XCTAssertEqual(
            analyticsService.context, context, "AnalyticsService context should be properly set")
        let scoringContext = await scoringService.context
        XCTAssertEqual(scoringContext, context, "ScoringService context should be properly set")
    }

    func testSaveOperation() throws {
        let team = try teamService.createTeam(name: "Test Team", level: 2, division: "Senior")
        XCTAssertNotNil(team.id, "Team should have an ID after creation")
    }

    func testRollbackOperation() throws {
        // Create team but don't save it yet
        let team = Team(context: context)
        team.id = UUID()
        team.name = "Test Team"
        team.level = 2
        team.division = "Senior"
        team.createdDate = Date()

        let teamId = team.id
        XCTAssertNotNil(teamId, "Team ID should not be nil before rollback")

        // Rollback should remove the unsaved team
        teamService.rollback()

        // After rollback, the team should no longer exist
        guard let teamId = teamId else {
            XCTFail("Team ID should not be nil")
            return
        }
        let request: NSFetchRequest<Team> = Team.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", teamId as CVarArg)
        let results = try context.fetch(request)
        XCTAssertTrue(results.isEmpty, "Team should not exist after rollback")
    }

    func testRefreshOperation() throws {
        let team = try teamService.createTeam(name: "Test Team", level: 2, division: "Senior")
        XCTAssertNoThrow(teamService.refresh(team), "Refresh should not throw errors")
    }

    // MARK: - TeamServiceProtocol Tests

    func testCreateTeam() throws {
        let team = try teamService.createTeam(name: "Test Team", level: 2, division: "Senior")

        XCTAssertEqual(team.name, "Test Team")
        XCTAssertEqual(team.level, 2)
        XCTAssertEqual(team.division, "Senior")
        XCTAssertNotNil(team.id)
        XCTAssertNotNil(team.createdDate)
    }

    func testFetchTeams() throws {
        _ = try teamService.createTeam(name: "Team A", level: 1, division: "Junior")
        _ = try teamService.createTeam(name: "Team B", level: 2, division: "Senior")

        let teams = try teamService.fetchTeams()
        XCTAssertEqual(teams.count, 2)
        XCTAssertEqual(teams[0].name, "Team A")  // Should be sorted by name
        XCTAssertEqual(teams[1].name, "Team B")
    }

    func testAddAthlete() throws {
        let team = try teamService.createTeam(name: "Test Team", level: 1, division: "Junior")

        let athlete = try teamService.addAthlete(to: team, name: "Test Athlete")

        XCTAssertEqual(athlete.name, "Test Athlete")
        XCTAssertEqual(athlete.team, team)
        XCTAssertNotNil(athlete.id)
    }

    // MARK: - SkillManagementService Tests

    func testAddSkill() throws {
        // Create a team (which auto-creates a routine)
        let team = try teamService.createTeam(name: "Skill Test Team", level: 1, division: "Junior")
        guard let routine = team.routine else {
            XCTFail("Team should have a routine")
            return
        }

        let skill = skillService.addSkill(
            to: routine, name: "Back Handspring", difficulty: "Level Appropriate",
            sectionName: "Tumbling", sectionNumber: 1)

        XCTAssertNotNil(skill, "Skill should be created")
        XCTAssertEqual(skill?.name, "Back Handspring")
        XCTAssertEqual(skill?.difficulty, "Level Appropriate")
        XCTAssertEqual(skill?.sectionName, "Tumbling")
        XCTAssertNotNil(skill?.id)
    }

    func testGetSkills() throws {
        // Create a team (which auto-creates a routine)
        let team = try teamService.createTeam(name: "Skills Fetch Team", level: 1, division: "Junior")
        guard let routine = team.routine else {
            XCTFail("Team should have a routine")
            return
        }

        _ = skillService.addSkill(
            to: routine, name: "Skill 1", difficulty: "Level Appropriate",
            sectionName: "Tumbling", sectionNumber: 1)
        _ = skillService.addSkill(
            to: routine, name: "Skill 2", difficulty: "Advanced",
            sectionName: "Stunts", sectionNumber: 2)

        let skills = skillService.getSkills(for: routine)
        XCTAssertEqual(skills.count, 2)
    }

    // MARK: - PracticeSessionServiceProtocol Tests

    func testCreatePracticeSession() throws {
        let team = try teamService.createTeam(name: "Test Team", level: 1, division: "Junior")
        let session = try practiceSessionService.createPracticeSession(
            for: team, date: Date(), focus: "Tumbling", notes: "Great practice")

        XCTAssertEqual(session.focus, "Tumbling")
        XCTAssertEqual(session.notes, "Great practice")
        XCTAssertEqual(session.team, team)
        XCTAssertNotNil(session.id)
    }

    func testRecordPerformance() throws {
        let team = try teamService.createTeam(name: "Test Team", level: 1, division: "Junior")
        let session = try practiceSessionService.createPracticeSession(
            for: team, date: Date(), focus: "Tumbling", notes: nil)
        let athlete = try teamService.addAthlete(to: team, name: "Test Athlete")
        guard let routine = team.routine else {
            XCTFail("Team should have a routine")
            return
        }
        guard let skill = skillService.addSkill(
            to: routine, name: "Back Handspring", difficulty: "Level Appropriate",
            sectionName: "Tumbling", sectionNumber: 1) else {
            XCTFail("Skill should be created")
            return
        }

        let performance = try practiceSessionService.recordPerformance(
            session: session, skill: skill, athlete: athlete, status: "Hit", deduction: 0.0,
            notes: "Perfect execution")

        XCTAssertEqual(performance.status, "Hit")
        XCTAssertEqual(performance.deductionValue, 0.0)
        XCTAssertEqual(performance.notes, "Perfect execution")
        XCTAssertEqual(performance.session, session)
        XCTAssertEqual(performance.skill, skill)
        XCTAssertEqual(performance.athlete, athlete)
    }

    // MARK: - AnalyticsServiceProtocol Tests

    func testGeneratePerformanceProfile() async throws {
        let team = try teamService.createTeam(name: "Test Team", level: 1, division: "Junior")
        let athlete = try teamService.addAthlete(to: team, name: "Test Athlete")

        // Ensure athlete has an ID
        XCTAssertNotNil(athlete.id, "Athlete should have an ID")

        let profile = try await analyticsService.generatePerformanceProfile(for: athlete)

        // Should return a profile even for athlete with no performance data
        XCTAssertNotNil(profile, "Profile should not be nil")
        XCTAssertNotNil(profile?.athleteID, "Profile should contain an athlete ID")
        XCTAssertEqual(
            profile?.athleteName, "Test Athlete", "Profile should contain the correct athlete name")
        XCTAssertEqual(
            profile?.workload.totalSkills, 0, "Athlete with no skills should have 0 total skills")
        XCTAssertEqual(
            profile?.performanceStats.totalAttempts, 0,
            "Athlete with no performances should have 0 attempts")
    }

    func testCalculateTeamRankings() async throws {
        let team = try teamService.createTeam(name: "Test Team", level: 1, division: "Junior")
        _ = try teamService.addAthlete(to: team, name: "Athlete 1")
        _ = try teamService.addAthlete(to: team, name: "Athlete 2")

        let rankings = try await analyticsService.calculateTeamRankings(for: team)

        // Rankings will be empty if athletes have no performance data
        // This is expected behavior - only athletes with performances get ranked
        XCTAssertEqual(
            rankings.count, 0, "Rankings should be empty when athletes have no performance data")

        // If we want to test with actual rankings, we'd need to add performance data first
        // For now, just verify the method doesn't crash and returns an empty array
    }

    func testGeneratePracticeAnalytics() async throws {
        let team = try teamService.createTeam(name: "Test Team", level: 1, division: "Junior")
        let session = try practiceSessionService.createPracticeSession(
            for: team, date: Date(), focus: "Tumbling", notes: nil)

        let analytics = try await analyticsService.generatePracticeAnalytics(for: session)

        XCTAssertEqual(analytics.attempts, 0)  // No performances yet
        XCTAssertEqual(analytics.hitRate, 0)
    }

    // MARK: - ScoringServiceProtocol Tests

    func testCalculateRoutineScore() async throws {
        let team = try teamService.createTeam(name: "Test Team", level: 1, division: "Junior")

        let score = try await scoringService.calculateRoutineScore(for: team)

        // Should return nil for team with no routine
        XCTAssertNil(score, "Score should be nil for team with no routine")
    }

    func testGenerateScoringGuidance() async throws {
        let team = try teamService.createTeam(name: "Test Team", level: 2, division: "Senior")

        let guidance = try await scoringService.generateScoringGuidance(for: team)

        XCTAssertFalse(guidance.isEmpty, "Should generate guidance")
        XCTAssertTrue(guidance.contains { $0.category == "General" })
    }

    func testValidateRoutineCompliance() async throws {
        let team = try teamService.createTeam(name: "Test Team", level: 1, division: "Junior")

        let issues = try await scoringService.validateRoutineCompliance(for: team)

        // Team has a routine (auto-created) but no skills, so expect compliance issues
        XCTAssertFalse(issues.isEmpty, "Should find compliance issues for team with empty routine")
        XCTAssertTrue(issues.contains { $0.issue.contains("Insufficient skills") || $0.issue.contains("Missing required") })
    }

    func testCalculateRoutineScore_withValidRoutine_returnsScore() async throws {
        // GIVEN: A team with a routine and some skills
        let team = try teamService.createTeam(
            name: "Scoring Test Team", level: 5, division: "Senior")
        guard let routine = team.routine else {
            XCTFail("Routine should have been created with the team.")
            return
        }

        // Add a mix of skills to the routine
        let skill1 = Skill(context: context)
        skill1.id = UUID()
        skill1.name = "BACK HANDSPRING"
        skill1.difficulty = "Level Appropriate"
        skill1.sectionName = "Standing Tumbling"
        skill1.routine = routine

        let skill2 = Skill(context: context)
        skill2.id = UUID()
        skill2.name = "LIB"
        skill2.difficulty = "Advanced"
        skill2.sectionName = "Stunts"
        skill2.routine = routine

        try context.save()

        // WHEN: The routine score is calculated
        let score = try await scoringService.calculateRoutineScore(for: team)

        // THEN: A valid score object should be returned
        XCTAssertNotNil(score, "The calculated score should not be nil for a routine with skills.")
        XCTAssertGreaterThan(score!.totalScore, 0, "The total score should be greater than zero.")
        XCTAssertGreaterThan(
            score!.standingTumbling.difficulty, 0,
            "Standing tumbling should contribute to the score.")
        XCTAssertGreaterThan(score!.stunts.difficulty, 0, "Stunts should contribute to the score.")
    }

    // MARK: - Error Handling Tests

    func testErrorHandling() throws {
        // Test that services properly handle validation errors

        // Test with valid data to ensure services work correctly
        XCTAssertNoThrow(
            try teamService.createTeam(name: "Valid Team", level: 1, division: "Junior"))

        // Test skill creation with valid routine
        let skillTeam = try teamService.createTeam(name: "Skill Error Team", level: 1, division: "Junior")
        guard let skillRoutine = skillTeam.routine else {
            XCTFail("Team should have a routine")
            return
        }
        let validSkill = skillService.addSkill(
            to: skillRoutine, name: "Valid Skill", difficulty: "Level Appropriate",
            sectionName: "Tumbling", sectionNumber: 1)
        XCTAssertNotNil(validSkill, "Should create skill with valid data")

        // Test with invalid data that should throw errors
        XCTAssertThrowsError(
            try teamService.createTeam(name: "Edge Case Team", level: -1, division: "Junior")
        ) { error in
            XCTAssertTrue(error is DataServiceError)
            if case .invalidParameter(let message) = error as? DataServiceError {
                XCTAssertEqual(message, "Team level must be between 1 and 7")
            } else {
                XCTFail("Expected invalidParameter error")
            }
        }

        // Test with empty name
        XCTAssertThrowsError(try teamService.createTeam(name: " ", level: 1, division: "Junior")) {
            error in
            XCTAssertTrue(error is DataServiceError)
            if case .invalidParameter(let message) = error as? DataServiceError {
                XCTAssertEqual(message, "Team name cannot be empty")
            } else {
                XCTFail("Expected invalidParameter error")
            }
        }

        // Test adding athlete with invalid name
        let team = try teamService.createTeam(name: "Test Team", level: 1, division: nil)
        XCTAssertThrowsError(try teamService.addAthlete(to: team, name: "")) { error in
            XCTAssertTrue(
                error is DataServiceError, "Expected a DataServiceError for invalid athlete name.")
        }
    }
}
