import XCTest
import CoreData
@testable import CheerCenter

/// Tests for service protocol conformance and functionality
final class ServiceProtocolTests: XCTestCase {
    var context: NSManagedObjectContext!
    var teamService: TeamService!
    
    override func setUp() {
        super.setUp()
        
        // Use shared Core Data stack to prevent model conflicts
        context = SharedTestCoreDataStack.shared.managedObjectContext
        teamService = TeamService(context: context)
        
        // Clear any existing test data
        try? SharedTestCoreDataStack.shared.clearAllData()
    }
    
    override func tearDown() {
        context = nil
        teamService = nil
        super.tearDown()
    }
    
    // MARK: - DataServiceProtocol Tests
    
    func testDataServiceProtocolConformance() {
        XCTAssertNotNil(teamService, "TeamService should not be nil")
        XCTAssertTrue(teamService != nil, "TeamService should conform to DataServiceProtocol")
    }
    
    func testContextProperty() {
        XCTAssertEqual(teamService.context, context, "Context should be properly set")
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
        let request: NSFetchRequest<Team> = Team.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", teamId! as CVarArg) // Force unwrap is acceptable here because we asserted it above.
        let results = try context.fetch(request)
        XCTAssertTrue(results.isEmpty, "Team should not exist after rollback")
    }
    
    func testRefreshOperation() throws {
        let team = try teamService.createTeam(name: "Test Team", level: 2, division: "Senior")
        teamService.refresh(team)
        // Refresh should not throw errors
        XCTAssertNotNil(team.id)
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
        XCTAssertEqual(teams[0].name, "Team A") // Should be sorted by name
        XCTAssertEqual(teams[1].name, "Team B")
    }
    
    func testUpdateTeam() throws {
        let team = try teamService.createTeam(name: "Original Name", level: 1, division: "Junior")
        
        try teamService.updateTeam(team, name: "Updated Name", level: 2, division: "Senior")
        
        XCTAssertEqual(team.name, "Updated Name")
        XCTAssertEqual(team.level, 2)
        XCTAssertEqual(team.division, "Senior")
    }
    
    func testDeleteTeam() throws {
        let team = try teamService.createTeam(name: "To Delete", level: 1, division: "Junior")
        let teamId = try XCTUnwrap(team.id, "Team ID should not be nil after creation")
        
        try teamService.deleteTeam(team)
        
        // Verify team is deleted
        let request: NSFetchRequest<Team> = Team.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", teamId as CVarArg)
        let results = try context.fetch(request)
        XCTAssertTrue(results.isEmpty, "Team should be deleted")
    }
    
    func testAddAthlete() throws {
        let team = try teamService.createTeam(name: "Test Team", level: 1, division: "Junior")
        
        let athlete = try teamService.addAthlete(to: team, name: "Test Athlete")
        
        XCTAssertEqual(athlete.name, "Test Athlete")
        XCTAssertEqual(athlete.team, team)
        XCTAssertNotNil(athlete.id)
    }
    
    func testRemoveAthlete() throws {
        let team = try teamService.createTeam(name: "Test Team", level: 1, division: "Junior")
        let athlete = try teamService.addAthlete(to: team, name: "Test Athlete")
        let athleteId = try XCTUnwrap(athlete.id, "Athlete ID should not be nil after creation")
        
        try teamService.removeAthlete(athlete, from: team)
        
        // Verify athlete is deleted
        let request: NSFetchRequest<Athlete> = Athlete.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", athleteId as CVarArg)
        let results = try context.fetch(request)
        XCTAssertTrue(results.isEmpty, "Athlete should be deleted")
    }
    
    // MARK: - Error Handling Tests
    
    func testCreateTeamWithInvalidData() {
        // Test with empty name (should be handled by Core Data validation)
        XCTAssertThrowsError(try teamService.createTeam(name: "", level: 1, division: "Junior"))
    }
    
    func testUpdateNonExistentTeam() {
        let fakeTeam = Team(context: context)
        fakeTeam.id = UUID()
        fakeTeam.name = "Fake Team"
        fakeTeam.level = 1  // Set required field
        fakeTeam.createdDate = Date()  // Set required field
        
        // This should not throw an error, but the team won't be saved
        XCTAssertNoThrow(try teamService.updateTeam(fakeTeam, name: "Updated", level: nil, division: nil))
    }
}
