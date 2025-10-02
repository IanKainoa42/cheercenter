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
    var backgroundTaskService: BackgroundTaskService!
    var crudService: CRUDService<Team>!
    
    override func setUp() {
        super.setUp()
        
        // Create in-memory Core Data stack for testing
        let container = NSPersistentContainer(name: "CheerCenter")
        let description = NSPersistentStoreDescription()
        description.type = NSInMemoryStoreType
        container.persistentStoreDescriptions = [description]
        
        container.loadPersistentStores { _, error in
            XCTAssertNil(error, "Failed to load in-memory store")
        }
        
        context = container.viewContext
        
        // Initialize all services
        teamService = TeamService(context: context)
        skillService = SkillService(context: context)
        practiceSessionService = PracticeSessionService(context: context)
        analyticsService = AnalyticsService(context: context)
        scoringService = ScoringService(context: context)
        backgroundTaskService = BackgroundTaskService()
        crudService = CRUDService<Team>(context: context)
    }
    
    override func tearDown() {
        context = nil
        teamService = nil
        skillService = nil
        practiceSessionService = nil
        analyticsService = nil
        scoringService = nil
        backgroundTaskService = nil
        crudService = nil
        super.tearDown()
    }
    
    // MARK: - DataServiceProtocol Conformance Tests
    
    func testDataServiceProtocolConformance() {
        XCTAssertTrue(teamService is DataServiceProtocol, "TeamService should conform to DataServiceProtocol")
        XCTAssertTrue(skillService is DataServiceProtocol, "SkillService should conform to DataServiceProtocol")
        XCTAssertTrue(practiceSessionService is DataServiceProtocol, "PracticeSessionService should conform to DataServiceProtocol")
        XCTAssertTrue(analyticsService is DataServiceProtocol, "AnalyticsService should conform to DataServiceProtocol")
        XCTAssertTrue(scoringService is DataServiceProtocol, "ScoringService should conform to DataServiceProtocol")
        XCTAssertTrue(crudService is DataServiceProtocol, "CRUDService should conform to DataServiceProtocol")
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
        XCTAssertTrue(crudService is CRUDServiceProtocol, "CRUDService should conform to CRUDServiceProtocol")
    }
    
    func testCRUDCreate() throws {
        let team = try crudService.create()
        XCTAssertNotNil(team.id, "Created team should have an ID")
        XCTAssertTrue(team is Team, "Created entity should be of correct type")
    }
    
    func testCRUDFetch() throws {
        let team = try crudService.create()
        team.name = "Test Team"
        try crudService.save()
        
        let teams = try crudService.fetch(predicate: nil, sortDescriptors: nil)
        XCTAssertEqual(teams.count, 1)
        XCTAssertEqual(teams.first?.name, "Test Team")
    }
    
    func testCRUDFetchFirst() throws {
        let team = try crudService.create()
        team.name = "Test Team"
        try crudService.save()
        
        let foundTeam = try crudService.fetchFirst(predicate: NSPredicate(format: "name == %@", "Test Team"))
        XCTAssertNotNil(foundTeam)
        XCTAssertEqual(foundTeam?.name, "Test Team")
    }
    
    func testCRUDDelete() throws {
        let team = try crudService.create()
        let teamId = team.id!
        
        try crudService.delete(team)
        
        let teams = try crudService.fetch(predicate: nil, sortDescriptors: nil)
        XCTAssertTrue(teams.isEmpty, "Team should be deleted")
    }
    
    // MARK: - TeamServiceProtocol Tests
    
    func testTeamServiceProtocolConformance() {
        XCTAssertTrue(teamService is TeamServiceProtocol, "TeamService should conform to TeamServiceProtocol")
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
        XCTAssertTrue(skillService is SkillServiceProtocol, "SkillService should conform to SkillServiceProtocol")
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
        XCTAssertTrue(practiceSessionService is PracticeSessionServiceProtocol, "PracticeSessionService should conform to PracticeSessionServiceProtocol")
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
        XCTAssertTrue(analyticsService is AnalyticsServiceProtocol, "AnalyticsService should conform to AnalyticsServiceProtocol")
    }
    
    func testGeneratePerformanceProfile() async throws {
        let team = try teamService.createTeam(name: "Test Team", level: 1, division: "Junior")
        let athlete = try teamService.addAthlete(to: team, name: "Test Athlete")
        
        let profile = try await analyticsService.generatePerformanceProfile(for: athlete)
        
        // Should return nil for athlete with no performance data
        XCTAssertNil(profile, "Profile should be nil for athlete with no performance data")
    }
    
    func testCalculateTeamRankings() async throws {
        let team = try teamService.createTeam(name: "Test Team", level: 1, division: "Junior")
        let athlete1 = try teamService.addAthlete(to: team, name: "Athlete 1")
        let athlete2 = try teamService.addAthlete(to: team, name: "Athlete 2")
        
        let rankings = try await analyticsService.calculateTeamRankings(for: team)
        
        XCTAssertEqual(rankings.count, 2)
        XCTAssertEqual(rankings[0].athlete, athlete1)
        XCTAssertEqual(rankings[1].athlete, athlete2)
    }
    
    func testGeneratePracticeAnalytics() async throws {
        let team = try teamService.createTeam(name: "Test Team", level: 1, division: "Junior")
        let session = try practiceSessionService.createPracticeSession(for: team, date: Date(), focus: "Tumbling", notes: nil)
        
        let analytics = try await analyticsService.generatePracticeAnalytics(for: session)
        
        XCTAssertEqual(analytics.session, session)
        XCTAssertEqual(analytics.totals.attempts, 0) // No performances yet
        XCTAssertEqual(analytics.hitRate, 0)
    }
    
    // MARK: - ScoringServiceProtocol Tests
    
    func testScoringServiceProtocolConformance() {
        XCTAssertTrue(scoringService is ScoringServiceProtocol, "ScoringService should conform to ScoringServiceProtocol")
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
    
    // MARK: - BackgroundTaskProtocol Tests
    
    func testBackgroundTaskProtocolConformance() {
        XCTAssertTrue(backgroundTaskService is BackgroundTaskProtocol, "BackgroundTaskService should conform to BackgroundTaskProtocol")
    }
    
    func testPerformInBackground() async throws {
        let result = try await backgroundTaskService.performInBackground {
            return "Background Task Result"
        }
        
        XCTAssertEqual(result, "Background Task Result")
    }
    
    func testPerformWithBackgroundContext() async throws {
        let result = try await backgroundTaskService.performWithBackgroundContext { context in
            let team = Team(context: context)
            team.name = "Background Team"
            return team.name
        }
        
        XCTAssertEqual(result, "Background Team")
    }
    
    // MARK: - Error Handling Tests
    
    func testErrorHandling() {
        // Test that services properly handle errors
        XCTAssertThrowsError(try teamService.createTeam(name: "", level: 1, division: "Junior"))
        XCTAssertThrowsError(try skillService.createSkill(name: "", difficulty: "", sectionName: nil))
    }
}
