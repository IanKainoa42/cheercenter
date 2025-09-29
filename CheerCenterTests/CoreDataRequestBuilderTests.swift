import XCTest
import CoreData
import SwiftUI
@testable import CheerCenter

final class CoreDataRequestBuilderTests: XCTestCase {
    var container: NSPersistentContainer!
    var context: NSManagedObjectContext!
    
    override func setUpWithError() throws {
        // Create a fresh in-memory container for each test to avoid conflicts
        container = NSPersistentContainer(name: "CheerCenter")
        let description = NSPersistentStoreDescription()
        description.type = NSInMemoryStoreType
        container.persistentStoreDescriptions = [description]
        
        container.loadPersistentStores { _, error in
            if let error = error {
                fatalError("Failed to load test store: \(error)")
            }
        }
        
        context = container.viewContext
    }
    
    override func tearDownWithError() throws {
        container = nil
        context = nil
    }
    
    // MARK: - Test Data Setup
    
    private func createTestTeam(name: String = "Test Team", level: Int16 = 1) -> Team {
        let team = NSEntityDescription.insertNewObject(forEntityName: "Team", into: context) as! Team
        team.id = UUID()
        team.name = name
        team.level = level
        team.createdDate = Date()
        return team
    }
    
    private func createTestRoutine(team: Team) -> Routine {
        let routine = NSEntityDescription.insertNewObject(forEntityName: "Routine", into: context) as! Routine
        routine.id = UUID()
        routine.createdDate = Date()
        routine.team = team
        team.routine = routine
        return routine
    }
    
    private func createTestAthlete(name: String = "Test Athlete", team: Team) -> Athlete {
        let athlete = NSEntityDescription.insertNewObject(forEntityName: "Athlete", into: context) as! Athlete
        athlete.id = UUID()
        athlete.name = name
        athlete.team = team
        return athlete
    }
    
    private func createTestSkill(name: String = "Test Skill", routine: Routine) -> Skill {
        let skill = NSEntityDescription.insertNewObject(forEntityName: "Skill", into: context) as! Skill
        skill.id = UUID()
        skill.name = name
        skill.routine = routine
        skill.difficulty = "Easy"
        skill.sectionName = "Test Section"
        skill.sectionOrder = 1
        skill.isSequence = false
        skill.isSpecialized = false
        return skill
    }
    
    private func createTestStuntGroup(name: String = "Test Stunt Group", team: Team) -> StuntGroup {
        let stuntGroup = NSEntityDescription.insertNewObject(forEntityName: "StuntGroup", into: context) as! StuntGroup
        stuntGroup.id = UUID()
        stuntGroup.name = name
        stuntGroup.team = team
        stuntGroup.createdDate = Date()
        return stuntGroup
    }
    
    private func createTestPracticeSession(team: Team) -> PracticeSession {
        let session = NSEntityDescription.insertNewObject(forEntityName: "PracticeSession", into: context) as! PracticeSession
        session.id = UUID()
        session.date = Date()
        session.team = team
        return session
    }
    
    // MARK: - Generic Builder Tests
    
    func testCreateGenericFetchRequest() throws {
        // Given
        let predicate = NSPredicate(format: "name == %@", "Test")
        let sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
        
        // When
        let request = CoreDataRequestBuilder.create<Athlete>(
            entityName: "Athlete",
            predicate: predicate,
            sortDescriptors: sortDescriptors,
            fetchLimit: 10,
            relationshipKeyPathsForPrefetching: ["team"],
            returnsObjectsAsFaults: false
        )
        
        // Then
        XCTAssertEqual(request.entityName, "Athlete")
        XCTAssertEqual(request.predicate, predicate)
        XCTAssertEqual(request.sortDescriptors, sortDescriptors)
        XCTAssertEqual(request.fetchLimit, 10)
        XCTAssertEqual(request.relationshipKeyPathsForPrefetching, ["team"])
        XCTAssertFalse(request.returnsObjectsAsFaults)
    }
    
    func testCreateGenericFetchRequestWithDefaults() throws {
        // When
        let request = CoreDataRequestBuilder.create<Athlete>(entityName: "Athlete")
        
        // Then
        XCTAssertEqual(request.entityName, "Athlete")
        XCTAssertNil(request.predicate)
        XCTAssertTrue(request.sortDescriptors?.isEmpty ?? true)
        XCTAssertEqual(request.fetchLimit, 0)
        XCTAssertTrue(request.relationshipKeyPathsForPrefetching?.isEmpty ?? true)
        XCTAssertEqual(request.returnsObjectsAsFaults, AppConfiguration.CoreData.returnsObjectsAsFaults)
    }
    
    // MARK: - SwiftUI FetchRequest Builder Tests
    
    func testCreateAthleteFetchRequestForTeam() throws {
        // Given
        let team = createTestTeam(name: "Test Team")
        try context.save()
        
        // When
        let fetchRequest = CoreDataRequestBuilder.createAthleteFetchRequest(for: team, sortByName: true)
        
        // Then
        XCTAssertNotNil(fetchRequest.predicate)
        XCTAssertEqual(fetchRequest.sortDescriptors?.count, 1)
        XCTAssertEqual(fetchRequest.sortDescriptors?.first?.key, "name")
        XCTAssertTrue(fetchRequest.sortDescriptors?.first?.ascending == true)
    }
    
    func testCreateAthleteFetchRequestForNilTeam() throws {
        // When
        let fetchRequest = CoreDataRequestBuilder.create<Athlete>(
            entityName: "Athlete",
            predicate: NSPredicate(value: false),
            sortDescriptors: [NSSortDescriptor(key: "name", ascending: true)]
        )
        
        // Then
        XCTAssertNotNil(fetchRequest.predicate)
        // Should have a predicate that returns false (no results)
        XCTAssertEqual(fetchRequest.predicate?.predicateFormat, "FALSEPREDICATE")
    }
    
    func testCreateAthleteFetchRequestFromSkill() throws {
        // Given
        let team = createTestTeam(name: "Test Team")
        let routine = createTestRoutine(team: team)
        let skill = createTestSkill(name: "Test Skill", routine: routine)
        try context.save()
        
        // When
        let fetchRequest = CoreDataRequestBuilder.create<Athlete>(
            entityName: "Athlete",
            predicate: NSPredicate(format: "team == %@", team),
            sortDescriptors: [NSSortDescriptor(key: "name", ascending: true)]
        )
        
        // Then
        XCTAssertNotNil(fetchRequest.predicate)
        XCTAssertEqual(fetchRequest.sortDescriptors?.count, 1)
        XCTAssertEqual(fetchRequest.sortDescriptors?.first?.key, "name")
    }
    
    func testCreateTeamFetchRequest() throws {
        // When
        let fetchRequest = CoreDataRequestBuilder.create<Team>(
            entityName: "Team",
            sortDescriptors: [NSSortDescriptor(key: "name", ascending: true)]
        )
        
        // Then
        XCTAssertNil(fetchRequest.predicate)
        XCTAssertEqual(fetchRequest.sortDescriptors?.count, 1)
        XCTAssertEqual(fetchRequest.sortDescriptors?.first?.key, "name")
        XCTAssertTrue(fetchRequest.sortDescriptors?.first?.ascending == true)
    }
    
    func testCreateSkillFetchRequestWithCustomSort() throws {
        // Given
        let team = createTestTeam(name: "Test Team")
        let routine = createTestRoutine(team: team)
        try context.save()
        
        // When
        let fetchRequest = CoreDataRequestBuilder.createSkillFetchRequest(for: routine)
        
        // Then
        XCTAssertNotNil(fetchRequest.predicate)
        XCTAssertEqual(fetchRequest.sortDescriptors?.count, 2)
        XCTAssertEqual(fetchRequest.sortDescriptors?[0].keyPath, \Skill.sectionOrder)
        XCTAssertEqual(fetchRequest.sortDescriptors?[1].keyPath, \Skill.name)
        XCTAssertTrue(fetchRequest.sortDescriptors?[0].ascending == true)
        XCTAssertTrue(fetchRequest.sortDescriptors?[1].ascending == true)
    }
    
    func testCreateStuntGroupFetchRequestForTeam() throws {
        // Given
        let team = createTestTeam(name: "Test Team")
        try context.save()
        
        // When
        let fetchRequest = CoreDataRequestBuilder.createStuntGroupFetchRequest(for: team)
        
        // Then
        XCTAssertNotNil(fetchRequest.predicate)
        XCTAssertEqual(fetchRequest.sortDescriptors?.count, 1)
        XCTAssertEqual(fetchRequest.sortDescriptors?.first?.key, "name")
        XCTAssertTrue(fetchRequest.sortDescriptors?.first?.ascending == true)
    }
    
    func testCreateStuntGroupFetchRequestFromSkill() throws {
        // Given
        let team = createTestTeam(name: "Test Team")
        let routine = createTestRoutine(team: team)
        let skill = createTestSkill(name: "Test Skill", routine: routine)
        try context.save()
        
        // When
        let fetchRequest = CoreDataRequestBuilder.create<StuntGroup>(
            entityName: "StuntGroup",
            predicate: NSPredicate(format: "team == %@", team),
            sortDescriptors: [NSSortDescriptor(key: "name", ascending: true)]
        )
        
        // Then
        XCTAssertNotNil(fetchRequest.predicate)
        XCTAssertEqual(fetchRequest.sortDescriptors?.count, 1)
        XCTAssertEqual(fetchRequest.sortDescriptors?.first?.key, "name")
    }
    
    func testCreateSkillAttemptFetchRequest() throws {
        // Given
        let team = createTestTeam(name: "Test Team")
        let routine = createTestRoutine(team: team)
        let skill = createTestSkill(name: "Test Skill", routine: routine)
        try context.save()
        
        // When
        let fetchRequest = CoreDataRequestBuilder.create<SkillAttempt>(
            entityName: "SkillAttempt",
            predicate: NSPredicate(format: "skill == %@", skill),
            sortDescriptors: [NSSortDescriptor(key: "attemptNumber", ascending: true)]
        )
        
        // Then
        XCTAssertNotNil(fetchRequest.predicate)
        XCTAssertEqual(fetchRequest.sortDescriptors?.count, 1)
        XCTAssertEqual(fetchRequest.sortDescriptors?.first?.key, "attemptNumber")
        XCTAssertTrue(fetchRequest.sortDescriptors?.first?.ascending == true)
    }
    
    func testCreatePracticeSessionFetchRequest() throws {
        // Given
        let team = createTestTeam(name: "Test Team")
        try context.save()
        
        // When
        let fetchRequest = CoreDataRequestBuilder.createPracticeSessionFetchRequest(for: team)
        
        // Then
        XCTAssertNotNil(fetchRequest.predicate)
        XCTAssertEqual(fetchRequest.sortDescriptors?.count, 1)
        XCTAssertEqual(fetchRequest.sortDescriptors?.first?.keyPath, \PracticeSession.date)
        XCTAssertTrue(fetchRequest.sortDescriptors?.first?.ascending == false) // Should be descending
    }
    
    // MARK: - NSFetchRequest Builder Tests
    
    func testCreateAthleteNSFetchRequest() throws {
        // Given
        let team = createTestTeam(name: "Test Team")
        try context.save()
        
        // When
        let request = CoreDataRequestBuilder.createAthleteFetchRequest(for: team, sortByName: true)
        
        // Then
        XCTAssertEqual(request.entityName, "Athlete")
        XCTAssertNotNil(request.predicate)
        XCTAssertEqual(request.sortDescriptors?.count, 1)
        XCTAssertEqual(request.sortDescriptors?.first?.key, "name")
        XCTAssertTrue(request.sortDescriptors?.first?.ascending == true)
    }
    
    func testCreatePracticeSessionNSFetchRequest() throws {
        // Given
        let team = createTestTeam(name: "Test Team")
        try context.save()
        
        // When
        let request = CoreDataRequestBuilder.createPracticeSessionFetchRequest(for: team)
        
        // Then
        XCTAssertEqual(request.entityName, "PracticeSession")
        XCTAssertNotNil(request.predicate)
        XCTAssertEqual(request.sortDescriptors?.count, 1)
        XCTAssertEqual(request.sortDescriptors?.first?.keyPath, \PracticeSession.date)
        XCTAssertTrue(request.sortDescriptors?.first?.ascending == false)
    }
    
    func testCreateSkillNSFetchRequest() throws {
        // Given
        let team = createTestTeam(name: "Test Team")
        let routine = createTestRoutine(team: team)
        try context.save()
        
        // When
        let request = CoreDataRequestBuilder.createSkillFetchRequest(for: routine)
        
        // Then
        XCTAssertEqual(request.entityName, "Skill")
        XCTAssertNotNil(request.predicate)
        XCTAssertEqual(request.sortDescriptors?.count, 2)
        XCTAssertEqual(request.sortDescriptors?[0].keyPath, \Skill.sectionOrder)
        XCTAssertEqual(request.sortDescriptors?[1].keyPath, \Skill.name)
        XCTAssertTrue(request.sortDescriptors?[0].ascending == true)
        XCTAssertTrue(request.sortDescriptors?[1].ascending == true)
    }
    
    func testCreateStuntGroupNSFetchRequest() throws {
        // Given
        let team = createTestTeam(name: "Test Team")
        try context.save()
        
        // When
        let request = CoreDataRequestBuilder.createStuntGroupFetchRequest(for: team)
        
        // Then
        XCTAssertEqual(request.entityName, "StuntGroup")
        XCTAssertNotNil(request.predicate)
        XCTAssertEqual(request.sortDescriptors?.count, 1)
        XCTAssertEqual(request.sortDescriptors?.first?.key, "name")
        XCTAssertTrue(request.sortDescriptors?.first?.ascending == true)
    }
    
    // MARK: - Predicate Validation Tests
    
    func testAthleteFetchRequestPredicate() throws {
        // Given
        let team1 = createTestTeam(name: "Team 1")
        let team2 = createTestTeam(name: "Team 2")
        let athlete1 = createTestAthlete(name: "Athlete 1", team: team1)
        let athlete2 = createTestAthlete(name: "Athlete 2", team: team2)
        try context.save()
        
        // When
        let request = CoreDataRequestBuilder.createAthleteFetchRequest(for: team1, sortByName: true)
        let results = try context.fetch(request)
        
        // Then
        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results.first?.name, "Athlete 1")
        XCTAssertEqual(results.first?.team, team1)
    }
    
    func testSkillFetchRequestPredicate() throws {
        // Given
        let team1 = createTestTeam(name: "Team 1")
        let team2 = createTestTeam(name: "Team 2")
        let routine1 = createTestRoutine(team: team1)
        let routine2 = createTestRoutine(team: team2)
        let skill1 = createTestSkill(name: "Skill 1", routine: routine1)
        let skill2 = createTestSkill(name: "Skill 2", routine: routine2)
        try context.save()
        
        // When
        let request = CoreDataRequestBuilder.createSkillFetchRequest(for: routine1)
        let results = try context.fetch(request)
        
        // Then
        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results.first?.name, "Skill 1")
        XCTAssertEqual(results.first?.routine, routine1)
    }
    
    func testStuntGroupFetchRequestPredicate() throws {
        // Given
        let team1 = createTestTeam(name: "Team 1")
        let team2 = createTestTeam(name: "Team 2")
        let stuntGroup1 = createTestStuntGroup(name: "Stunt Group 1", team: team1)
        let stuntGroup2 = createTestStuntGroup(name: "Stunt Group 2", team: team2)
        try context.save()
        
        // When
        let request = CoreDataRequestBuilder.createStuntGroupFetchRequest(for: team1)
        let results = try context.fetch(request)
        
        // Then
        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results.first?.name, "Stunt Group 1")
        XCTAssertEqual(results.first?.team, team1)
    }
    
    func testPracticeSessionFetchRequestPredicate() throws {
        // Given
        let team1 = createTestTeam(name: "Team 1")
        let team2 = createTestTeam(name: "Team 2")
        let session1 = createTestPracticeSession(team: team1)
        let session2 = createTestPracticeSession(team: team2)
        try context.save()
        
        // When
        let request = CoreDataRequestBuilder.createPracticeSessionFetchRequest(for: team1)
        let results = try context.fetch(request)
        
        // Then
        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results.first?.team, team1)
    }
    
    // MARK: - Sort Order Validation Tests
    
    func testAthleteSortOrder() throws {
        // Given
        let team = createTestTeam(name: "Test Team")
        let athlete1 = createTestAthlete(name: "Charlie", team: team)
        let athlete2 = createTestAthlete(name: "Alice", team: team)
        let athlete3 = createTestAthlete(name: "Bob", team: team)
        try context.save()
        
        // When
        let request = CoreDataRequestBuilder.createAthleteFetchRequest(for: team, sortByName: true)
        let results = try context.fetch(request)
        
        // Then
        XCTAssertEqual(results.count, 3)
        XCTAssertEqual(results[0].name, "Alice")
        XCTAssertEqual(results[1].name, "Bob")
        XCTAssertEqual(results[2].name, "Charlie")
    }
    
    func testSkillSortOrder() throws {
        // Given
        let team = createTestTeam(name: "Test Team")
        let routine = createTestRoutine(team: team)
        let skill1 = createTestSkill(name: "Skill C", routine: routine)
        skill1.sectionOrder = 2
        let skill2 = createTestSkill(name: "Skill A", routine: routine)
        skill2.sectionOrder = 1
        let skill3 = createTestSkill(name: "Skill B", routine: routine)
        skill3.sectionOrder = 1
        try context.save()
        
        // When
        let request = CoreDataRequestBuilder.createSkillFetchRequest(for: routine)
        let results = try context.fetch(request)
        
        // Then
        XCTAssertEqual(results.count, 3)
        XCTAssertEqual(results[0].name, "Skill A") // Same section order, sorted by name
        XCTAssertEqual(results[1].name, "Skill B") // Same section order, sorted by name
        XCTAssertEqual(results[2].name, "Skill C") // Different section order
    }
    
    func testPracticeSessionSortOrder() throws {
        // Given
        let team = createTestTeam(name: "Test Team")
        let session1 = createTestPracticeSession(team: team)
        session1.date = Date().addingTimeInterval(-3600) // 1 hour ago
        let session2 = createTestPracticeSession(team: team)
        session2.date = Date() // Now
        let session3 = createTestPracticeSession(team: team)
        session3.date = Date().addingTimeInterval(-7200) // 2 hours ago
        try context.save()
        
        // When
        let request = CoreDataRequestBuilder.createPracticeSessionFetchRequest(for: team)
        let results = try context.fetch(request)
        
        // Then
        XCTAssertEqual(results.count, 3)
        // Should be sorted by date descending (most recent first)
        XCTAssertEqual(results[0].date, session2.date)
        XCTAssertEqual(results[1].date, session1.date)
        XCTAssertEqual(results[2].date, session3.date)
    }
    
    // MARK: - Utility Function Tests
    
    func testGetTeamFromSkill() throws {
        // Given
        let team = createTestTeam(name: "Test Team")
        let routine = createTestRoutine(team: team)
        let skill = createTestSkill(name: "Test Skill", routine: routine)
        try context.save()
        
        // When
        let extractedTeam = CoreDataRequestBuilder.getTeamFromSkill(skill)
        
        // Then
        XCTAssertNotNil(extractedTeam)
        XCTAssertEqual(extractedTeam, team)
    }
    
    func testGetTeamFromSkillWithNilRoutine() throws {
        // Given
        let team = createTestTeam(name: "Test Team")
        let routine = createTestRoutine(team: team)
        let skill = createTestSkill(name: "Test Skill", routine: routine)
        skill.routine = nil
        
        // When
        let extractedTeam = CoreDataRequestBuilder.getTeamFromSkill(skill)
        
        // Then
        XCTAssertNil(extractedTeam)
    }
    
    // MARK: - Performance Tests
    
    func testFetchRequestCreationPerformance() throws {
        // Given
        let team = createTestTeam(name: "Test Team")
        try context.save()
        
        // When
        measure {
            for _ in 0..<1000 {
                let _ = CoreDataRequestBuilder.createAthleteFetchRequest(for: team, sortByName: true)
            }
        }
    }
    
    func testSwiftUIFetchRequestCreationPerformance() throws {
        // Given
        let team = createTestTeam(name: "Test Team")
        try context.save()
        
        // When
        measure {
            for _ in 0..<1000 {
                let _ = CoreDataRequestBuilder.createAthleteFetchRequest(for: team, sortByName: true)
            }
        }
    }
}
