import XCTest
import CoreData
@testable import CheerCenter

/// Comprehensive tests for all service protocol conformance and functionality
final class ServiceProtocolConformanceTests: XCTestCase {
    var context: NSManagedObjectContext!
    var teamService: TeamService!
    var skillService: SkillService!
    var practiceSessionService: PracticeSessionService!
    var analyticsService: AnalyticsService!
    var scoringService: ScoringService!
    var crudService: CRUDService<Team>!
    
    override func setUp() {
        super.setUp()
        
        // Use shared Core Data stack to prevent model conflicts
        context = SharedTestCoreDataStack.shared.managedObjectContext
        
        // Ensure we have a valid coordinator
        guard let coordinator = context.persistentStoreCoordinator else {
            XCTFail("No persistent store coordinator available")
            return
        }
        
        // Clear any existing test data BEFORE initializing the background context pool
        try? SharedTestCoreDataStack.shared.clearAllData()
        
        // Initialize BackgroundContextPool for analytics service
        BackgroundContextPool.initialize(with: coordinator)
        
        // Initialize all services
        teamService = TeamService(context: context)
        skillService = SkillService(context: context)
        practiceSessionService = PracticeSessionService(context: context)
        analyticsService = AnalyticsService(context: context)
        scoringService = ScoringService(context: context)
        crudService = CRUDService<Team>(context: context)
    }
    
    override func tearDown() {
        // Clear the background context pool to prevent cross-test contamination
        BackgroundContextPool.shared.clearPool()
        
        context = nil
        teamService = nil
        skillService = nil
        practiceSessionService = nil
        analyticsService = nil
        scoringService = nil
        crudService = nil
        super.tearDown()
    }
    
    // MARK: - DataServiceProtocol Conformance Tests
    
    func testDataServiceProtocolConformance() {
        XCTAssertNotNil(teamService, "TeamService should not be nil")
        XCTAssertNotNil(skillService, "SkillService should not be nil")
        XCTAssertNotNil(practiceSessionService, "PracticeSessionService should not be nil")
        XCTAssertNotNil(analyticsService, "AnalyticsService should not be nil")
        XCTAssertNotNil(scoringService, "ScoringService should not be nil")
        XCTAssertNotNil(crudService, "CRUDService should not be nil")
    }
    
    func testContextProperty() {
        XCTAssertEqual(teamService.context, context, "TeamService context should be properly set")
        XCTAssertEqual(skillService.context, context, "SkillService context should be properly set")
        XCTAssertEqual(practiceSessionService.context, context, "PracticeSessionService context should be properly set")
        XCTAssertEqual(analyticsService.context, context, "AnalyticsService context should be properly set")
        XCTAssertEqual(scoringService.context, context, "ScoringService context should be properly set")
        XCTAssertEqual(crudService.context, context, "CRUDService context should be properly set")
    }
    
    // MARK: - CRUDServiceProtocol Tests
    
    func testCRUDServiceProtocolConformance() {
        XCTAssertNotNil(crudService, "CRUDService should not be nil")
    }
    
    func testCRUDCreate() throws {
        let team = try crudService.create()
        // Set ALL required fields before saving
        team.id = UUID()
        team.name = "Test Team"
        team.level = 1
        team.createdDate = Date()
        try crudService.save()
        
        XCTAssertNotNil(team.id, "Created team should have an ID")
        XCTAssertNotNil(team, "Created entity should not be nil")
    }
    
    func testCRUDFetch() throws {
        let team = try crudService.create()
        // Set ALL required fields before saving
        team.id = UUID()
        team.name = "Test Team"
        team.level = 1
        team.createdDate = Date()
        try crudService.save()
        
        let teams = try crudService.fetch(predicate: nil, sortDescriptors: nil)
        XCTAssertEqual(teams.count, 1)
        XCTAssertEqual(teams.first?.name, "Test Team")
    }
    
    func testCRUDFetchFirst() throws {
        let team = try crudService.create()
        // Set ALL required fields before saving
        team.id = UUID()
        team.name = "Test Team"
        team.level = 1
        team.createdDate = Date()
        try crudService.save()
        
        let foundTeam = try crudService.fetchFirst(predicate: NSPredicate(format: "name == %@", "Test Team"))
        XCTAssertNotNil(foundTeam)
        XCTAssertEqual(foundTeam?.name, "Test Team")
    }
    
    func testCRUDDelete() throws {
        let team = try crudService.create()
        // Set ALL required fields before saving
        team.id = UUID()
        team.name = "Test Team"
        team.level = 1
        team.createdDate = Date()
        try crudService.save()
        
        try crudService.delete(team)
        
        let teams = try crudService.fetch(predicate: nil, sortDescriptors: nil)
        XCTAssertTrue(teams.isEmpty, "Team should be deleted")
    }
    
    // MARK: - TeamServiceProtocol Tests
    
    func testTeamServiceProtocolConformance() {
        XCTAssertNotNil(teamService, "TeamService should not be nil")
    }
    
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
        XCTAssertEqual(teams[0].name, "Team A") // Should be sorted by name
        XCTAssertEqual(teams[1].name, "Team B")
    }
    
    func testAddAthlete() throws {
        let team = try teamService.createTeam(name: "Test Team", level: 1, division: "Junior")
        
        let athlete = try teamService.addAthlete(to: team, name: "Test Athlete")
        
        XCTAssertEqual(athlete.name, "Test Athlete")
        XCTAssertEqual(athlete.team, team)
        XCTAssertNotNil(athlete.id)
    }
    
    // MARK: - SkillServiceProtocol Tests
    
    func testSkillServiceProtocolConformance() {
        XCTAssertNotNil(skillService, "SkillService should not be nil")
    }
    
    func testCreateSkill() throws {
        let skill = try skillService.createSkill(name: "Back Handspring", difficulty: "Level Appropriate", sectionName: "Tumbling")
        
        XCTAssertEqual(skill.name, "Back Handspring")
        XCTAssertEqual(skill.difficulty, "Level Appropriate")
        XCTAssertEqual(skill.sectionName, "Tumbling")
        XCTAssertNotNil(skill.id)
    }
    
    func testFetchSkills() throws {
        _ = try skillService.createSkill(name: "Skill 1", difficulty: "Level Appropriate", sectionName: "Tumbling")
        _ = try skillService.createSkill(name: "Skill 2", difficulty: "Advanced", sectionName: "Stunts")
        
        let skills = try skillService.fetchSkills(for: nil)
        XCTAssertEqual(skills.count, 2)
    }
    
    // MARK: - PracticeSessionServiceProtocol Tests
    
    func testPracticeSessionServiceProtocolConformance() {
        XCTAssertNotNil(practiceSessionService, "PracticeSessionService should not be nil")
    }
    
    func testCreatePracticeSession() throws {
        let team = try teamService.createTeam(name: "Test Team", level: 1, division: "Junior")
        let session = try practiceSessionService.createPracticeSession(for: team, date: Date(), focus: "Tumbling", notes: "Great practice")
        
        XCTAssertEqual(session.focus, "Tumbling")
        XCTAssertEqual(session.notes, "Great practice")
        XCTAssertEqual(session.team, team)
        XCTAssertNotNil(session.id)
    }
    
    func testRecordPerformance() throws {
        let team = try teamService.createTeam(name: "Test Team", level: 1, division: "Junior")
        let session = try practiceSessionService.createPracticeSession(for: team, date: Date(), focus: "Tumbling", notes: nil)
        let athlete = try teamService.addAthlete(to: team, name: "Test Athlete")
        let skill = try skillService.createSkill(name: "Back Handspring", difficulty: "Level Appropriate", sectionName: "Tumbling")
        
        let performance = try practiceSessionService.recordPerformance(session: session, skill: skill, athlete: athlete, status: "Hit", deduction: 0.0, notes: "Perfect execution")
        
        XCTAssertEqual(performance.status, "Hit")
        XCTAssertEqual(performance.deductionValue, 0.0)
        XCTAssertEqual(performance.notes, "Perfect execution")
        XCTAssertEqual(performance.session, session)
        XCTAssertEqual(performance.skill, skill)
        XCTAssertEqual(performance.athlete, athlete)
    }
    
    // MARK: - AnalyticsServiceProtocol Tests
    
    func testAnalyticsServiceProtocolConformance() {
        XCTAssertNotNil(analyticsService, "AnalyticsService should not be nil")
    }
    
    func testGeneratePerformanceProfile() async throws {
        let team = try teamService.createTeam(name: "Test Team", level: 1, division: "Junior")
        let athlete = try teamService.addAthlete(to: team, name: "Test Athlete")
        
        // Ensure athlete has an ID
        XCTAssertNotNil(athlete.id, "Athlete should have an ID")
        
        let profile = try await analyticsService.generatePerformanceProfile(for: athlete)
        
        // Should return a profile even for athlete with no performance data
        XCTAssertNotNil(profile, "Profile should not be nil")
        XCTAssertNotNil(profile?.athleteID, "Profile should contain an athlete ID")
        XCTAssertEqual(profile?.athleteName, "Test Athlete", "Profile should contain the correct athlete name")
        XCTAssertEqual(profile?.workload.totalSkills, 0, "Athlete with no skills should have 0 total skills")
        XCTAssertEqual(profile?.performanceStats.totalAttempts, 0, "Athlete with no performances should have 0 attempts")
    }
    
    func testCalculateTeamRankings() async throws {
        let team = try teamService.createTeam(name: "Test Team", level: 1, division: "Junior")
        _ = try teamService.addAthlete(to: team, name: "Athlete 1")
        _ = try teamService.addAthlete(to: team, name: "Athlete 2")
        
        let rankings = try await analyticsService.calculateTeamRankings(for: team)
        
        // Rankings will be empty if athletes have no performance data
        // This is expected behavior - only athletes with performances get ranked
        XCTAssertEqual(rankings.count, 0, "Rankings should be empty when athletes have no performance data")
        
        // If we want to test with actual rankings, we'd need to add performance data first
        // For now, just verify the method doesn't crash and returns an empty array
    }
    
    func testGeneratePracticeAnalytics() async throws {
        let team = try teamService.createTeam(name: "Test Team", level: 1, division: "Junior")
        let session = try practiceSessionService.createPracticeSession(for: team, date: Date(), focus: "Tumbling", notes: nil)
        
        let analytics = try await analyticsService.generatePracticeAnalytics(for: session)
        
        XCTAssertEqual(analytics.attempts, 0) // No performances yet
        XCTAssertEqual(analytics.hitRate, 0)
    }
    
    // MARK: - ScoringServiceProtocol Tests
    
    func testScoringServiceProtocolConformance() {
        XCTAssertNotNil(scoringService, "ScoringService should not be nil")
    }
    
    func testCalculateRoutineScore() throws {
        let team = try teamService.createTeam(name: "Test Team", level: 1, division: "Junior")
        
        let score = try scoringService.calculateRoutineScore(for: team)
        
        // Should return nil for team with no routine
        XCTAssertNil(score, "Score should be nil for team with no routine")
    }
    
    func testGenerateScoringGuidance() throws {
        let team = try teamService.createTeam(name: "Test Team", level: 2, division: "Senior")
        
        let guidance = try scoringService.generateScoringGuidance(for: team)
        
        XCTAssertFalse(guidance.isEmpty, "Should generate guidance")
        XCTAssertTrue(guidance.contains { $0.category == "General" })
    }
    
    func testValidateRoutineCompliance() throws {
        let team = try teamService.createTeam(name: "Test Team", level: 1, division: "Junior")
        
        let issues = try scoringService.validateRoutineCompliance(for: team)
        
        XCTAssertFalse(issues.isEmpty, "Should find compliance issues for team with no routine")
        XCTAssertTrue(issues.contains { $0.issue.contains("No routine found") })
    }
    
    // MARK: - Error Handling Tests
    
    func testErrorHandling() throws {
        // Test that services properly handle errors
        
        // Test with valid data to ensure services work correctly
        XCTAssertNoThrow(try teamService.createTeam(name: "Valid Team", level: 1, division: "Junior"))
        XCTAssertNoThrow(try skillService.createSkill(name: "Valid Skill", difficulty: "Level Appropriate", sectionName: "Tumbling"))
        
        // Test with invalid data that should throw errors
        XCTAssertThrowsError(try teamService.createTeam(name: "Edge Case Team", level: -1, division: "Junior")) { error in
            XCTAssertTrue(error is DataServiceError)
            if case .invalidParameter(let message) = error as? DataServiceError {
                XCTAssertEqual(message, "Team level must be between 1 and 7")
            } else {
                XCTFail("Expected invalidParameter error")
            }
        }
        
        XCTAssertThrowsError(try teamService.createTeam(name: "Special Characters !@#$%", level: 999, division: nil)) { error in
            XCTAssertTrue(error is DataServiceError)
            if case .invalidParameter(let message) = error as? DataServiceError {
                XCTAssertEqual(message, "Team level must be between 1 and 7")
            } else {
                XCTFail("Expected invalidParameter error")
            }
        }
        
        // Test that services can handle various valid data types correctly
        XCTAssertNoThrow(try skillService.createSkill(name: "Very Long Skill Name That Exceeds Normal Length", difficulty: "Level Appropriate", sectionName: "Tumbling"))
    }
}
