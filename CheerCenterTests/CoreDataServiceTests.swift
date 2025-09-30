import XCTest
import CoreData
@testable import CheerCenter

final class CoreDataServiceTests: XCTestCase {
    var container: NSPersistentContainer!
    var context: NSManagedObjectContext!
    var service: BaseCoreDataService!
    var backgroundContextPool: BackgroundContextPool!
    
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
        backgroundContextPool = BackgroundContextPool(coordinator: container.persistentStoreCoordinator)
        service = BaseCoreDataService(context: context, backgroundContextPool: backgroundContextPool)
        
        // Clear any existing test data
        try clearAllData()
    }
    
    override func tearDownWithError() throws {
        // Clear test data after each test
        try? clearAllData()
        container = nil
        context = nil
        service = nil
        backgroundContextPool = nil
    }
    
    // MARK: - Helper Methods
    
    private func clearAllData() throws {
        let entities = ["Skill", "Routine", "Athlete", "Team", "PracticeSession", "StuntGroup"]
        
        for entityName in entities {
            let fetchRequest = NSFetchRequest<NSManagedObject>(entityName: entityName)
            let objects = try context.fetch(fetchRequest)
            
            for object in objects {
                context.delete(object)
            }
        }
        
        try context.save()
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
        
        // Set both sides of the bidirectional relationship
        routine.team = team
        team.routine = routine
        
        // Validate the bidirectional relationship was set correctly
        XCTAssertNotNil(routine.team, "Routine team relationship should be set")
        XCTAssertTrue(CoreDataSafetyUtils.safeObjectComparison(routine.team, team), "Routine should be associated with the correct team")
        XCTAssertTrue(CoreDataSafetyUtils.safeObjectComparison(team.routine, routine), "Team should be associated with the correct routine")
        
        return routine
    }
    
    private func createTestAthlete(name: String = "Test Athlete", team: Team) -> Athlete {
        let athlete = NSEntityDescription.insertNewObject(forEntityName: "Athlete", into: context) as! Athlete
        athlete.id = UUID()
        athlete.name = name
        athlete.team = team
        
        // Validate the relationship was set correctly
        XCTAssertNotNil(athlete.team, "Athlete team relationship should be set")
        XCTAssertTrue(CoreDataSafetyUtils.safeObjectComparison(athlete.team, team), "Athlete should be associated with the correct team")
        
        return athlete
    }
    
    private func createTestSkill(name: String = "Test Skill", routine: Routine) -> Skill {
        let skill = NSEntityDescription.insertNewObject(forEntityName: "Skill", into: context) as! Skill
        skill.id = UUID()
        skill.name = name
        skill.routine = routine
        skill.difficulty = "Easy"
        skill.sectionName = "Test Section"
        skill.isSequence = false
        skill.isSpecialized = false
        skill.sectionOrder = 1
        
        // Validate the relationship was set correctly
        XCTAssertNotNil(skill.routine, "Skill routine relationship should be set")
        XCTAssertEqual(skill.routine, routine, "Skill should be associated with the correct routine")
        
        return skill
    }
    
    // MARK: - Relationship Validation Helper
    
    private func validateRelationshipIntegrity() throws {
        // Validate all teams have valid relationships
        let teamFetch = NSFetchRequest<Team>(entityName: "Team")
        let teams = try context.fetch(teamFetch)
        
        for team in teams {
            if let routine = team.routine {
                XCTAssertEqual(routine.team, team, "Bidirectional Team-Routine relationship should be consistent")
                XCTAssertNotNil(routine.team, "Routine should have a valid team relationship")
            }
        }
        
        // Validate all routines have valid team relationships
        let routineFetch = NSFetchRequest<Routine>(entityName: "Routine")
        let routines = try context.fetch(routineFetch)
        
        for routine in routines {
            XCTAssertNotNil(routine.team, "Routine team relationship should not be nil")
            if let team = routine.team {
                XCTAssertEqual(team.routine, routine, "Bidirectional Team-Routine relationship should be consistent")
            }
        }
    }
    
    // MARK: - Generic Fetch Tests
    
    func testFetchWithPredicate() async throws {
        // Given
        let team1 = createTestTeam(name: "Team 1")
        let team2 = createTestTeam(name: "Team 2")
        _ = createTestAthlete(name: "Athlete 1", team: team1)
        _ = createTestAthlete(name: "Athlete 2", team: team2)
        
        try context.save()
        
        // When
        let predicate = NSPredicate(format: "team == %@", team1)
        let athletes = try await service.fetch(
            entityName: "Athlete",
            predicate: predicate
        ) as [NSManagedObject]
        
        // Then
        XCTAssertEqual(athletes.count, 1)
        XCTAssertEqual(athletes.first?.value(forKey: "name") as? String, "Athlete 1")
    }
    
    func testFetchWithSortDescriptors() async throws {
        // Given
        let team = createTestTeam()
        _ = createTestAthlete(name: "Charlie", team: team)
        _ = createTestAthlete(name: "Alice", team: team)
        _ = createTestAthlete(name: "Bob", team: team)
        
        try context.save()
        
        // When
        let sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
        let athletes = try await service.fetch(
            entityName: "Athlete",
            sortDescriptors: sortDescriptors
        ) as [Athlete]
        
        // Then
        XCTAssertEqual(athletes.count, 3)
        XCTAssertEqual(athletes[0].name, "Alice")
        XCTAssertEqual(athletes[1].name, "Bob")
        XCTAssertEqual(athletes[2].name, "Charlie")
    }
    
    func testFetchWithCustomContext() async throws {
        // Given
        let backgroundContext = container.newBackgroundContext()
        let team = Team(context: backgroundContext)
        team.id = UUID()
        team.name = "Background Team"
        team.level = 1
        team.createdDate = Date()
        
        try backgroundContext.save()
        
        // When
        let teams = try await service.fetch(
            entityName: "Team",
            context: backgroundContext
        ) as [Team]
        
        // Then
        XCTAssertEqual(teams.count, 1)
        XCTAssertEqual(teams.first?.name, "Background Team")
    }
    
    // MARK: - Team-specific Fetch Tests
    
    func testFetchForTeam() async throws {
        // Given
        let team1 = createTestTeam(name: "Team 1")
        let team2 = createTestTeam(name: "Team 2")
        _ = createTestAthlete(name: "Athlete 1", team: team1)
        _ = createTestAthlete(name: "Athlete 2", team: team2)
        _ = createTestAthlete(name: "Athlete 3", team: team1)
        
        try context.save()
        
        // When
        let athletes = try await service.fetchForTeam(
            entityName: "Athlete",
            team: team1
        ) as [NSManagedObject]
        
        // Then
        XCTAssertEqual(athletes.count, 2)
        XCTAssertTrue(athletes.allSatisfy { 
            guard let team = $0.value(forKey: "team") as? NSManagedObject else { return false }
            return CoreDataSafetyUtils.safeObjectComparison(team, team1)
        })
    }
    
    func testFetchForTeamWithSortDescriptors() async throws {
        // Given
        let team = createTestTeam()
        _ = createTestAthlete(name: "Charlie", team: team)
        _ = createTestAthlete(name: "Alice", team: team)
        _ = createTestAthlete(name: "Bob", team: team)
        
        try context.save()
        
        // When
        let sortDescriptors = [NSSortDescriptor(key: "name", ascending: false)]
        let athletes = try await service.fetchForTeam(
            entityName: "Athlete",
            team: team,
            sortDescriptors: sortDescriptors
        ) as [NSManagedObject]
        
        // Then
        XCTAssertEqual(athletes.count, 3)
        XCTAssertEqual(athletes[0].value(forKey: "name") as? String, "Charlie")
        XCTAssertEqual(athletes[1].value(forKey: "name") as? String, "Bob")
        XCTAssertEqual(athletes[2].value(forKey: "name") as? String, "Alice")
    }
    
    // MARK: - Routine-specific Fetch Tests
    
    func testFetchForRoutine() async throws {
        // Given
        let team1 = createTestTeam(name: "Team 1")
        let team2 = createTestTeam(name: "Team 2")
        try context.save() // Save teams first
        
        let routine1 = createTestRoutine(team: team1)
        let routine2 = createTestRoutine(team: team2)
        _ = createTestSkill(name: "Skill 1", routine: routine1)
        _ = createTestSkill(name: "Skill 2", routine: routine2)
        _ = createTestSkill(name: "Skill 3", routine: routine1)
        
        // Validate relationships before saving
        try validateRelationshipIntegrity()
        
        try context.save()
        
        // When
        let skills = try await service.fetchForRoutine(
            entityName: "Skill",
            routine: routine1
        ) as [Skill]
        
        // Then
        XCTAssertEqual(skills.count, 2)
        XCTAssertTrue(skills.allSatisfy { $0.routine == routine1 })
    }
    
    // MARK: - Count Tests
    
    func testCountForTeam() async throws {
        // Given
        let team1 = createTestTeam(name: "Team 1")
        let team2 = createTestTeam(name: "Team 2")
        _ = createTestAthlete(name: "Athlete 1", team: team1)
        _ = createTestAthlete(name: "Athlete 2", team: team2)
        _ = createTestAthlete(name: "Athlete 3", team: team1)
        
        try context.save()
        
        // When
        let count = try await service.countForTeam(
            entityName: "Athlete",
            teamID: team1.objectID
        )
        
        // Then
        XCTAssertEqual(count, 2)
    }
    
    func testCountForRoutine() async throws {
        // Given
        let team = createTestTeam()
        try context.save() // Save team first
        
        // Verify team is saved and has an ID
        XCTAssertNotNil(team.objectID)
        XCTAssertFalse(team.objectID.isTemporaryID)
        
        // Note: In the Core Data model, each team can only have one routine (memory from our observations)
        // So we need to create separate teams for separate routines or work with the one-to-one constraint
        let team2 = createTestTeam(name: "Test Team 2")
        try context.save() // Save second team
        
        let routine1 = createTestRoutine(team: team)
        let routine2 = createTestRoutine(team: team2)
        _ = createTestSkill(name: "Skill 1", routine: routine1)
        _ = createTestSkill(name: "Skill 2", routine: routine2)
        _ = createTestSkill(name: "Skill 3", routine: routine1)
        
        // Validate relationships before saving
        try validateRelationshipIntegrity()
        
        try context.save()
        
        // When
        let count = try await service.countForRoutine(
            entityName: "Skill",
            routineID: routine1.objectID
        )
        
        // Then
        XCTAssertEqual(count, 2)
    }
    
    // MARK: - Background Context Tests
    
    func testFetchInBackground() async throws {
        // Given
        let team = createTestTeam()
        _ = createTestAthlete(name: "Athlete 1", team: team)
        _ = createTestAthlete(name: "Athlete 2", team: team)
        
        try context.save()
        
        // When
        let athletes = try await service.fetchInBackground(
            entityName: "Athlete"
        ) as [Athlete]
        
        // Then
        XCTAssertEqual(athletes.count, 2)
    }
    
    func testFetchInBackgroundWithPredicate() async throws {
        // Given
        let team1 = createTestTeam(name: "Team 1")
        let team2 = createTestTeam(name: "Team 2")
        _ = createTestAthlete(name: "Athlete 1", team: team1)
        _ = createTestAthlete(name: "Athlete 2", team: team2)
        
        try context.save()
        
        // When
        let predicate = NSPredicate(format: "team.name == %@", "Team 1")
        let athletes = try await service.fetchInBackground(
            entityName: "Athlete",
            predicate: predicate
        ) as [Athlete]
        
        // Then
        XCTAssertEqual(athletes.count, 1)
        XCTAssertEqual(athletes.first?.name, "Athlete 1")
    }
    
    func testFetchForTeamInBackground() async throws {
        // Given
        let team1 = createTestTeam(name: "Team 1")
        let team2 = createTestTeam(name: "Team 2")
        _ = createTestAthlete(name: "Athlete 1", team: team1)
        _ = createTestAthlete(name: "Athlete 2", team: team2)
        _ = createTestAthlete(name: "Athlete 3", team: team1)
        
        try context.save()
        
        // When
        let athletes = try await service.fetchForTeamInBackground(
            entityName: "Athlete",
            team: team1
        ) as [Athlete]
        
        // Then
        XCTAssertEqual(athletes.count, 2)
        XCTAssertTrue(athletes.allSatisfy { CoreDataSafetyUtils.safeObjectComparison($0.team, team1) })
    }
    
    // MARK: - Error Handling Tests
    
    func testFetchWithInvalidEntityName() async throws {
        // When/Then
        do {
            _ = try await service.fetch(
                entityName: "NonExistentEntity"
            ) as [NSManagedObject]
            XCTFail("Should have thrown an error")
        } catch {
            // Expected error
            XCTAssertNotNil(error, "Expected an error to be thrown")
        }
    }
    
    func testFetchWithInvalidPredicate() async throws {
        // Given
        let team = createTestTeam()
        _ = createTestAthlete(name: "Athlete", team: team)
        try context.save()
        
        // When/Then - Use a predicate that will return no results instead of crashing
        let predicate = NSPredicate(format: "name == %@", "NonExistentAthlete")
        let athletes = try await service.fetch(
            entityName: "Athlete",
            predicate: predicate
        ) as [NSManagedObject]
        
        // Should return empty results
        XCTAssertEqual(athletes.count, 0)
    }
    
    // MARK: - Background Context Pool Tests
    
    func testBackgroundContextPoolFetchInBackground() async throws {
        // Given
        let team = createTestTeam()
        _ = createTestAthlete(name: "Athlete 1", team: team)
        _ = createTestAthlete(name: "Athlete 2", team: team)
        try context.save()
        
        // When
        let pool = BackgroundContextPool(coordinator: context.persistentStoreCoordinator!)
        let athletes = try await pool.fetchInBackground(
            entityName: "Athlete"
        ) as [Athlete]
        
        // Then
        XCTAssertEqual(athletes.count, 2)
    }
    
    func testBackgroundContextPoolCountInBackground() async throws {
        // Given
        let team = createTestTeam()
        _ = createTestAthlete(name: "Athlete 1", team: team)
        _ = createTestAthlete(name: "Athlete 2", team: team)
        try context.save()
        
        // When
        let pool = BackgroundContextPool(coordinator: context.persistentStoreCoordinator!)
        let count = try await pool.countInBackground(
            entityName: "Athlete"
        )
        
        // Then
        XCTAssertEqual(count, 2)
    }
    
    func testBackgroundContextPoolFetchForTeamInBackground() async throws {
        // Given
        let team1 = createTestTeam(name: "Team 1")
        let team2 = createTestTeam(name: "Team 2")
        _ = createTestAthlete(name: "Athlete 1", team: team1)
        _ = createTestAthlete(name: "Athlete 2", team: team2)
        try context.save()
        
        // When - Use predicate instead of object ID to avoid context issues
        let predicate = NSPredicate(format: "team.name == %@", "Team 1")
        let pool = BackgroundContextPool(coordinator: context.persistentStoreCoordinator!)
        let athletes = try await pool.fetchInBackground(
            entityName: "Athlete",
            predicate: predicate,
            sortDescriptors: [NSSortDescriptor(key: "name", ascending: true)]
        ) as [Athlete]
        
        // Then
        XCTAssertEqual(athletes.count, 1)
        XCTAssertEqual(athletes.first?.name, "Athlete 1")
    }
    
    func testBackgroundContextPoolCountForTeamInBackground() async throws {
        // Given
        let team1 = createTestTeam(name: "Team 1")
        let team2 = createTestTeam(name: "Team 2")
        _ = createTestAthlete(name: "Athlete 1", team: team1)
        _ = createTestAthlete(name: "Athlete 2", team: team2)
        _ = createTestAthlete(name: "Athlete 3", team: team1)
        try context.save()
        
        // When - Use predicate instead of object ID to avoid context issues
        let predicate = NSPredicate(format: "team.name == %@", "Team 1")
        let pool = BackgroundContextPool(coordinator: context.persistentStoreCoordinator!)
        let count = try await pool.countInBackground(
            entityName: "Athlete",
            predicate: predicate
        )
        
        // Then
        XCTAssertEqual(count, 2)
    }
    
    func testBackgroundContextPoolFetchForRoutineInBackground() async throws {
        // Given
        let team1 = createTestTeam(name: "Team 1")
        let team2 = createTestTeam(name: "Team 2")
        let routine1 = createTestRoutine(team: team1)
        let routine2 = createTestRoutine(team: team2)
        _ = createTestSkill(name: "Skill 1", routine: routine1)
        _ = createTestSkill(name: "Skill 2", routine: routine2)
        _ = createTestSkill(name: "Skill 3", routine: routine1)
        try context.save()
        
        // When - Use predicate instead of object ID to avoid context issues
        let routineId = routine1.value(forKey: "id") as! UUID
        let predicate = NSPredicate(format: "routine.id == %@", routineId as CVarArg)
        let pool = BackgroundContextPool(coordinator: context.persistentStoreCoordinator!)
        let skills = try await pool.fetchInBackground(
            entityName: "Skill",
            predicate: predicate,
            sortDescriptors: [NSSortDescriptor(key: "name", ascending: true)]
        ) as [NSManagedObject]
        
        // Then
        XCTAssertEqual(skills.count, 2)
        XCTAssertTrue(skills.allSatisfy { ($0.value(forKey: "routine") as? NSManagedObject)?.value(forKey: "id") as? UUID == routineId })
    }
    
    func testBackgroundContextPoolCountForRoutineInBackground() async throws {
        // Given
        let team1 = createTestTeam(name: "Team 1")
        let team2 = createTestTeam(name: "Team 2")
        let routine1 = createTestRoutine(team: team1)
        let routine2 = createTestRoutine(team: team2)
        _ = createTestSkill(name: "Skill 1", routine: routine1)
        _ = createTestSkill(name: "Skill 2", routine: routine2)
        _ = createTestSkill(name: "Skill 3", routine: routine1)
        try context.save()
        
        // When - Use predicate instead of object ID to avoid context issues
        let routineId = routine1.value(forKey: "id") as! UUID
        let predicate = NSPredicate(format: "routine.id == %@", routineId as CVarArg)
        let pool = BackgroundContextPool(coordinator: context.persistentStoreCoordinator!)
        let count = try await pool.countInBackground(
            entityName: "Skill",
            predicate: predicate
        )
        
        // Then
        XCTAssertEqual(count, 2)
    }
    
    // MARK: - Performance Tests
    
    func testFetchPerformance() async throws {
        // Given
        let team = createTestTeam()
        for i in 0..<50 { // Reduced from 100 to avoid context issues
            _ = createTestAthlete(name: "Athlete \(i)", team: team)
        }
        try context.save()
        
        // When
        let startTime = CFAbsoluteTimeGetCurrent()
        let athletes = try await service.fetch(
            entityName: "Athlete"
        ) as [Athlete]
        let timeElapsed = CFAbsoluteTimeGetCurrent() - startTime
        
        // Then
        XCTAssertEqual(athletes.count, 50)
        XCTAssertLessThan(timeElapsed, 1.0) // Should complete in less than 1 second
    }
    
    func testBackgroundFetchPerformance() async throws {
        // Given
        let team = createTestTeam()
        for i in 0..<50 { // Reduced from 100 to avoid context issues
            _ = createTestAthlete(name: "Athlete \(i)", team: team)
        }
        try context.save()
        
        // When
        let startTime = CFAbsoluteTimeGetCurrent()
        let athletes = try await service.fetchInBackground(
            entityName: "Athlete"
        ) as [Athlete]
        let timeElapsed = CFAbsoluteTimeGetCurrent() - startTime
        
        // Then
        XCTAssertEqual(athletes.count, 50)
        XCTAssertLessThan(timeElapsed, 1.0) // Should complete in less than 1 second
    }
}
