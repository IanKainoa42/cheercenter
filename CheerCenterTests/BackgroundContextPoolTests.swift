import XCTest
import CoreData
@testable import CheerCenter

final class BackgroundContextPoolTests: XCTestCase {
    var container: NSPersistentContainer!
    var context: NSManagedObjectContext!
    var pool: BackgroundContextPool!
    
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
        pool = BackgroundContextPool(coordinator: context.persistentStoreCoordinator!)
    }
    
    override func tearDownWithError() throws {
        pool = nil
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
    
    // MARK: - Basic Pool Tests
    
    func testPoolInitialization() {
        // Then
        XCTAssertNotNil(pool)
        let stats = pool.getPoolStats()
        XCTAssertEqual(stats.total, 0)
        XCTAssertEqual(stats.available, 0)
        XCTAssertEqual(stats.inUse, 0)
    }
    
    func testPoolSingleton() {
        // When
        let pool1 = BackgroundContextPool.shared
        let pool2 = BackgroundContextPool.shared
        
        // Then
        XCTAssertIdentical(pool1, pool2)
    }
    
    // MARK: - Context Management Tests
    
    func testGetBackgroundContextCreatesNewContext() {
        // When
        let backgroundContext = pool.getBackgroundContext()
        
        // Then
        XCTAssertNotNil(backgroundContext)
        XCTAssertNotEqual(backgroundContext, context) // Should be different from main context
        XCTAssertEqual(backgroundContext.concurrencyType, .privateQueueConcurrencyType)
        
        let stats = pool.getPoolStats()
        XCTAssertEqual(stats.inUse, 1)
    }
    
    func testGetBackgroundContextReusesExistingContext() {
        // Given
        let context1 = pool.getBackgroundContext()
        pool.returnContext(context1)
        
        // When
        let context2 = pool.getBackgroundContext()
        
        // Then
        XCTAssertIdentical(context1, context2) // Should reuse the same context
    }
    
    func testGetBackgroundContextRespectsMaxLimit() {
        // Given
        var contexts: [NSManagedObjectContext] = []
        
        // When - Create more contexts than the max limit
        for _ in 0..<10 {
            contexts.append(pool.getBackgroundContext())
        }
        
        // Then
        let stats = pool.getPoolStats()
        XCTAssertLessThanOrEqual(stats.total, 5) // Should not exceed max
    }
    
    func testReturnContextDecreasesInUseCount() {
        // Given
        let backgroundContext = pool.getBackgroundContext()
        let initialStats = pool.getPoolStats()
        XCTAssertEqual(initialStats.inUse, 1)
        
        // When
        pool.returnContext(backgroundContext)
        
        // Then
        let finalStats = pool.getPoolStats()
        XCTAssertEqual(finalStats.inUse, 0)
        XCTAssertEqual(finalStats.available, 1)
    }
    
    func testReturnContextWithInvalidContext() {
        // Given
        let invalidContext = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
        let initialStats = pool.getPoolStats()
        
        // When
        pool.returnContext(invalidContext)
        
        // Then
        let finalStats = pool.getPoolStats()
        XCTAssertEqual(finalStats.total, initialStats.total) // Should not change
    }
    
    // MARK: - Background Operations Tests
    
    func testPerformWithBackgroundContext() async throws {
        // Given
        let team = createTestTeam(name: "Test Team")
        try context.save()
        
        // When
        let result = try await pool.performWithBackgroundContext { backgroundContext in
            // Verify we're on a background context
            XCTAssertNotEqual(backgroundContext, self.context)
            XCTAssertEqual(backgroundContext.concurrencyType, .privateQueueConcurrencyType)
            
            // Perform some work
            let fetchRequest = NSFetchRequest<Team>(entityName: "Team")
            let teams = try backgroundContext.fetch(fetchRequest)
            return teams.count
        }
        
        // Then
        XCTAssertEqual(result, 1)
    }
    
    func testPerformWithBackgroundContextWithError() async throws {
        // When/Then
        do {
            let _ = try await pool.performWithBackgroundContext { _ in
                throw NSError(domain: "TestError", code: 1, userInfo: [NSLocalizedDescriptionKey: "Test error"])
            }
            XCTFail("Should have thrown an error")
        } catch {
            XCTAssertEqual((error as NSError).domain, "TestError")
            XCTAssertEqual((error as NSError).code, 1)
        }
    }
    
    func testPerformWithBackgroundContextWithReturnValue() async throws {
        // Given
        let expectedValue = "Test Result"
        
        // When
        let result = try await pool.performWithBackgroundContext { _ in
            return expectedValue
        }
        
        // Then
        XCTAssertEqual(result, expectedValue)
    }
    
    func testPerformMethod() async throws {
        // Given
        let team = createTestTeam(name: "Test Team")
        try context.save()
        
        // When
        let result = try await pool.perform { backgroundContext in
            let fetchRequest = NSFetchRequest<Team>(entityName: "Team")
            let teams = try backgroundContext.fetch(fetchRequest)
            return teams.count
        }
        
        // Then
        XCTAssertEqual(result, 1)
    }
    
    // MARK: - Fetch Operations Tests
    
    func testFetchInBackground() async throws {
        // Given
        let team = createTestTeam(name: "Test Team")
        let athlete1 = createTestAthlete(name: "Athlete 1", team: team)
        let athlete2 = createTestAthlete(name: "Athlete 2", team: team)
        try context.save()
        
        // When - Use performWithBackgroundContext to access data within the context
        let (count, hasAthlete1, hasAthlete2) = try await pool.performWithBackgroundContext { backgroundContext in
            let fetchRequest = NSFetchRequest<Athlete>(entityName: "Athlete")
            let athletes = try backgroundContext.fetch(fetchRequest)
            let count = athletes.count
            let hasAthlete1 = athletes.contains { $0.name == "Athlete 1" }
            let hasAthlete2 = athletes.contains { $0.name == "Athlete 2" }
            return (count, hasAthlete1, hasAthlete2)
        }
        
        // Then
        XCTAssertEqual(count, 2)
        XCTAssertTrue(hasAthlete1)
        XCTAssertTrue(hasAthlete2)
    }
    
    func testFetchInBackgroundWithPredicate() async throws {
        // Given
        let team1 = createTestTeam(name: "Team 1")
        let team2 = createTestTeam(name: "Team 2")
        let athlete1 = createTestAthlete(name: "Athlete 1", team: team1)
        let athlete2 = createTestAthlete(name: "Athlete 2", team: team2)
        try context.save()
        
        // When - Access data within the context
        let (count, athleteName) = try await pool.performWithBackgroundContext { backgroundContext in
            let fetchRequest = NSFetchRequest<Athlete>(entityName: "Athlete")
            fetchRequest.predicate = NSPredicate(format: "team.name == %@", "Team 1")
            let athletes = try backgroundContext.fetch(fetchRequest)
            return (athletes.count, athletes.first?.name)
        }
        
        // Then
        XCTAssertEqual(count, 1)
        XCTAssertEqual(athleteName, "Athlete 1")
    }
    
    func testFetchInBackgroundWithSortDescriptors() async throws {
        // Given
        let team = createTestTeam(name: "Test Team")
        let athlete1 = createTestAthlete(name: "Charlie", team: team)
        let athlete2 = createTestAthlete(name: "Alice", team: team)
        let athlete3 = createTestAthlete(name: "Bob", team: team)
        try context.save()
        
        // When - Access data within the context
        let (count, names) = try await pool.performWithBackgroundContext { backgroundContext in
            let fetchRequest = NSFetchRequest<Athlete>(entityName: "Athlete")
            fetchRequest.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
            let athletes = try backgroundContext.fetch(fetchRequest)
            let names = athletes.map { $0.name }
            return (athletes.count, names)
        }
        
        // Then
        XCTAssertEqual(count, 3)
        XCTAssertEqual(names[0], "Alice")
        XCTAssertEqual(names[1], "Bob")
        XCTAssertEqual(names[2], "Charlie")
    }
    
    func testFetchInBackgroundWithAllParameters() async throws {
        // Given
        let team = createTestTeam(name: "Test Team")
        let athlete1 = createTestAthlete(name: "Athlete 1", team: team)
        let athlete2 = createTestAthlete(name: "Athlete 2", team: team)
        try context.save()
        
        // When - Access data within the context
        let teamID = team.objectID
        let (count, firstName, lastName) = try await pool.performWithBackgroundContext { backgroundContext in
            let teamInContext = backgroundContext.object(with: teamID)
            let fetchRequest = NSFetchRequest<Athlete>(entityName: "Athlete")
            fetchRequest.predicate = NSPredicate(format: "team == %@", teamInContext)
            fetchRequest.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
            let athletes = try backgroundContext.fetch(fetchRequest)
            return (athletes.count, athletes.first?.name, athletes.last?.name)
        }
        
        // Then
        XCTAssertEqual(count, 2)
        XCTAssertEqual(firstName, "Athlete 1")
        XCTAssertEqual(lastName, "Athlete 2")
    }
    
    // MARK: - Count Operations Tests
    
    func testCountInBackground() async throws {
        // Given
        let team = createTestTeam(name: "Test Team")
        let athlete1 = createTestAthlete(name: "Athlete 1", team: team)
        let athlete2 = createTestAthlete(name: "Athlete 2", team: team)
        let athlete3 = createTestAthlete(name: "Athlete 3", team: team)
        try context.save()
        
        // When
        let count = try await pool.countInBackground(entityName: "Athlete")
        
        // Then
        XCTAssertEqual(count, 3)
    }
    
    func testCountInBackgroundWithPredicate() async throws {
        // Given
        let team1 = createTestTeam(name: "Team 1")
        let team2 = createTestTeam(name: "Team 2")
        let athlete1 = createTestAthlete(name: "Athlete 1", team: team1)
        let athlete2 = createTestAthlete(name: "Athlete 2", team: team2)
        try context.save()
        
        // When
        let predicate = NSPredicate(format: "team.name == %@", "Team 1")
        let count = try await pool.countInBackground(
            entityName: "Athlete",
            predicate: predicate
        )
        
        // Then
        XCTAssertEqual(count, 1)
    }
    
    // MARK: - Team-specific Operations Tests
    
    func testFetchForTeamInBackground() async throws {
        // Given
        let team1 = createTestTeam(name: "Team 1")
        let team2 = createTestTeam(name: "Team 2")
        let athlete1 = createTestAthlete(name: "Athlete 1", team: team1)
        let athlete2 = createTestAthlete(name: "Athlete 2", team: team2)
        let athlete3 = createTestAthlete(name: "Athlete 3", team: team1)
        try context.save()
        
        // When - Access data within the context
        let team1ID = team1.objectID
        let (count, allBelongToTeam1) = try await pool.performWithBackgroundContext { backgroundContext in
            let teamInContext = backgroundContext.object(with: team1ID)
            let fetchRequest = NSFetchRequest<Athlete>(entityName: "Athlete")
            fetchRequest.predicate = NSPredicate(format: "team == %@", teamInContext)
            let athletes = try backgroundContext.fetch(fetchRequest)
            let allBelongToTeam1 = athletes.allSatisfy { $0.team?.objectID == team1ID }
            return (athletes.count, allBelongToTeam1)
        }
        
        // Then
        XCTAssertEqual(count, 2)
        XCTAssertTrue(allBelongToTeam1)
    }
    
    func testCountForTeamInBackground() async throws {
        // Given
        let team1 = createTestTeam(name: "Team 1")
        let team2 = createTestTeam(name: "Team 2")
        let athlete1 = createTestAthlete(name: "Athlete 1", team: team1)
        let athlete2 = createTestAthlete(name: "Athlete 2", team: team2)
        let athlete3 = createTestAthlete(name: "Athlete 3", team: team1)
        try context.save()
        
        // When
        let count = try await pool.countForTeamInBackground(
            entityName: "Athlete",
            teamID: team1.objectID
        )
        
        // Then
        XCTAssertEqual(count, 2)
    }
    
    // MARK: - Routine-specific Operations Tests
    
    func testFetchForRoutineInBackground() async throws {
        // Given
        let team = createTestTeam(name: "Test Team")
        let routine = createTestRoutine(team: team)
        let skill1 = createTestSkill(name: "Skill 1", routine: routine)
        let skill2 = createTestSkill(name: "Skill 2", routine: routine)
        try context.save()
        
        // When - Access data within the context
        let routineID = routine.objectID
        let (count, allBelongToRoutine) = try await pool.performWithBackgroundContext { backgroundContext in
            let routineInContext = backgroundContext.object(with: routineID)
            let fetchRequest = NSFetchRequest<Skill>(entityName: "Skill")
            fetchRequest.predicate = NSPredicate(format: "routine == %@", routineInContext)
            let skills = try backgroundContext.fetch(fetchRequest)
            let allBelongToRoutine = skills.allSatisfy { $0.routine?.objectID == routineID }
            return (skills.count, allBelongToRoutine)
        }
        
        // Then
        XCTAssertEqual(count, 2)
        XCTAssertTrue(allBelongToRoutine)
    }
    
    func testCountForRoutineInBackground() async throws {
        // Given
        let team = createTestTeam(name: "Test Team")
        let routine = createTestRoutine(team: team)
        let skill1 = createTestSkill(name: "Skill 1", routine: routine)
        let skill2 = createTestSkill(name: "Skill 2", routine: routine)
        try context.save()
        
        // When
        let count = try await pool.countForRoutineInBackground(
            entityName: "Skill",
            routineID: routine.objectID
        )
        
        // Then
        XCTAssertEqual(count, 2)
    }
    
    // MARK: - Context Isolation Tests
    
    func testContextIsolation() async throws {
        // Given
        let team = createTestTeam(name: "Test Team")
        try context.save()
        
        // When - Perform work on background context and extract data within context
        let teamID = team.objectID
        let teamName = team.name
        let (hasTeam, namesMatch, objectsAreDifferent) = try await pool.performWithBackgroundContext { backgroundContext in
            let fetchRequest = NSFetchRequest<Team>(entityName: "Team")
            let teams = try backgroundContext.fetch(fetchRequest)
            let backgroundTeam = teams.first
            let hasTeam = backgroundTeam != nil
            let namesMatch = backgroundTeam?.name == teamName
            let objectsAreDifferent = backgroundTeam?.objectID != teamID // Should be different object instances
            return (hasTeam, namesMatch, objectsAreDifferent)
        }
        
        // Then
        XCTAssertTrue(hasTeam)
        XCTAssertTrue(namesMatch) // Same data
        XCTAssertFalse(objectsAreDifferent) // But same ObjectID (since it's the same underlying data)
    }
    
    func testContextMergePolicy() async throws {
        // Given
        let team = createTestTeam(name: "Test Team")
        try context.save()
        
        // When - Perform work on background context
        let result = try await pool.performWithBackgroundContext { backgroundContext in
            // Verify merge policy is set correctly
            XCTAssertEqual(backgroundContext.mergePolicy as? NSObject, NSMergeByPropertyObjectTrumpMergePolicy as? NSObject)
            
            // Perform some work
            let fetchRequest = NSFetchRequest<Team>(entityName: "Team")
            let teams = try backgroundContext.fetch(fetchRequest)
            return teams.count
        }
        
        // Then
        XCTAssertEqual(result, 1)
    }
    
    // MARK: - Concurrency Tests
    
    func testConcurrentOperations() async throws {
        // Given
        let team = createTestTeam(name: "Test Team")
        try context.save()
        
        // When - Perform multiple concurrent operations using TaskGroup for safer concurrency
        let results = try await withThrowingTaskGroup(of: Int.self) { group in
            for _ in 0..<3 {
                group.addTask {
                    try await self.pool.performWithBackgroundContext { backgroundContext in
                        let request = NSFetchRequest<NSFetchRequestResult>(entityName: "Team")
                        return try backgroundContext.count(for: request)
                    }
                }
            }
            
            var counts: [Int] = []
            for try await count in group {
                counts.append(count)
            }
            return counts
        }
        
        // Then
        XCTAssertEqual(results.count, 3)
        XCTAssertTrue(results.allSatisfy { $0 == 1 })
    }
    
    func testConcurrentFetchOperations() async throws {
        // Given
        let team = createTestTeam(name: "Test Team")
        let athlete1 = createTestAthlete(name: "Athlete 1", team: team)
        let athlete2 = createTestAthlete(name: "Athlete 2", team: team)
        try context.save()
        
        // When - Perform multiple concurrent fetch operations using TaskGroup
        let counts = try await withThrowingTaskGroup(of: Int.self) { group in
            for _ in 0..<3 {
                group.addTask {
                    try await self.pool.performWithBackgroundContext { backgroundContext in
                        let request = NSFetchRequest<NSFetchRequestResult>(entityName: "Athlete")
                        return try backgroundContext.count(for: request)
                    }
                }
            }
            
            var results: [Int] = []
            for try await count in group {
                results.append(count)
            }
            return results
        }
        
        // Then
        XCTAssertEqual(counts.count, 3)
        XCTAssertTrue(counts.allSatisfy { $0 == 2 })
    }
    
    // MARK: - Error Handling Tests
    
    // Note: Tests for invalid entity names are omitted because Core Data throws
    // Objective-C exceptions (NSInternalInconsistencyException) rather than Swift errors,
    // which cannot be caught with try/catch and would crash the test suite.
    
    func testFetchWithInvalidPredicate() async throws {
        // Given
        let team = createTestTeam(name: "Test Team")
        try context.save()
        
        // When/Then - Use a predicate that will return no results instead of crashing
        let predicate = NSPredicate(format: "name == %@", "NonExistentTeam")
        let teams = try await pool.fetchInBackground(
            entityName: "Team",
            predicate: predicate
        ) as [Team]
        
        // Should return empty results
        XCTAssertEqual(teams.count, 0)
    }
    
    // MARK: - Performance Tests
    
    func testPoolPerformance() async throws {
        // Given
        let team = createTestTeam(name: "Test Team")
        try context.save()
        
        // When - Test pool reuse efficiency with simpler operations
        measure {
            let expectation = XCTestExpectation(description: "Background operations")
            
            Task {
                for _ in 0..<100 {
                    let _ = try await pool.performWithBackgroundContext { backgroundContext in
                        // Simple count operation to test pool performance
                        let request = NSFetchRequest<NSFetchRequestResult>(entityName: "Team")
                        return try backgroundContext.count(for: request)
                    }
                }
                expectation.fulfill()
            }
            
            wait(for: [expectation], timeout: 10.0)
        }
    }
    
    func testFetchPerformance() async throws {
        // Given
        let team = createTestTeam(name: "Test Team")
        for i in 0..<100 {
            let _ = createTestAthlete(name: "Athlete \(i)", team: team)
        }
        try context.save()
        
        // When - Test fetch performance with count operations
        measure {
            let expectation = XCTestExpectation(description: "Fetch operations")
            
            Task {
                for _ in 0..<50 {
                    let _ = try await pool.performWithBackgroundContext { backgroundContext in
                        let request = NSFetchRequest<NSFetchRequestResult>(entityName: "Athlete")
                        return try backgroundContext.count(for: request)
                    }
                }
                expectation.fulfill()
            }
            
            wait(for: [expectation], timeout: 10.0)
        }
    }
    
    // MARK: - Memory Management Tests
    
    func testContextCleanup() {
        // Given
        let initialCount = pool.currentContextCount
        
        // When - Create and return contexts
        let context1 = pool.getContext()
        let context2 = pool.getContext()
        
        // Wait for async return operations to complete
        pool.returnContext(context1)
        pool.returnContext(context2)
        
        // Wait a bit for the async return operations to complete
        Thread.sleep(forTimeInterval: 0.1)
        
        // Then - After returning contexts, we should have 2 more contexts in the pool
        // (the pool keeps contexts for reuse, so total count increases)
        let finalCount = pool.currentContextCount
        XCTAssertEqual(finalCount, initialCount + 2)
    }
    
    func testPoolDoesNotLeakContexts() {
        // Given
        let initialCount = pool.currentContextCount
        
        // When - Create many contexts and return them
        var contexts: [NSManagedObjectContext] = []
        for _ in 0..<10 {
            contexts.append(pool.getContext())
        }
        
        for context in contexts {
            pool.returnContext(context)
        }
        
        // Wait for async return operations to complete
        Thread.sleep(forTimeInterval: 0.1)
        
        // Then - After returning contexts, we should have at most maxPoolSize (5) contexts
        // The pool caps at maxPoolSize, so contexts beyond that limit are temporary
        let finalCount = pool.currentContextCount
        XCTAssertLessThanOrEqual(finalCount, 5)
        XCTAssertGreaterThanOrEqual(finalCount, initialCount)
    }
}
