import XCTest
import CoreData
@testable import CheerCenter

/// Integration tests for complete team workflow scenarios
final class TeamWorkflowIntegrationTests: XCTestCase {
    var context: NSManagedObjectContext!
    var mockFactory: MockDataFactory!
    var teamDataService: TeamDataService!
    var skillManagementService: SkillManagementService!
    var athleteAnalyticsService: AthleteAnalyticsService!
    
    override func setUpWithError() throws {
        try super.setUpWithError()
        
        // Create in-memory Core Data stack for testing
        let container = NSPersistentContainer(name: "CheerCenter")
        let description = NSPersistentStoreDescription()
        description.type = NSInMemoryStoreType
        container.persistentStoreDescriptions = [description]
        
        container.loadPersistentStores { _, error in
            if let error = error {
                fatalError("Failed to load test store: \(error)")
            }
        }
        
        context = container.viewContext
        mockFactory = MockDataFactory(context: context)
        teamDataService = TeamDataService(context: context)
        skillManagementService = SkillManagementService(context: context)
        athleteAnalyticsService = AthleteAnalyticsService(context: context)
    }
    
    override func tearDownWithError() throws {
        mockFactory.cleanupAllData()
        context = nil
        mockFactory = nil
        teamDataService = nil
        skillManagementService = nil
        athleteAnalyticsService = nil
        try super.tearDownWithError()
    }
    
    // MARK: - Complete Team Creation Workflow
    
    func testCompleteTeamCreationWorkflow() async throws {
        // Given: A new team setup
        let teamName = "Elite Cheer Squad"
        let teamLevel: Int16 = 3
        let athleteNames = ["Sarah", "Emma", "Jessica", "Maya", "Olivia"]
        
        // When: Creating a complete team
        let team = try await teamDataService.createTeam(
            name: teamName,
            level: teamLevel,
            division: "Senior"
        )
        
        // Add athletes
        for athleteName in athleteNames {
            _ = try await teamDataService.addAthlete(to: team, name: athleteName)
        }
        
        // Create routine
        let routine = try await skillManagementService.createRoutine(for: team)
        
        // Add sections
        let stuntSection = try await skillManagementService.createSection(
            name: "Stunts",
            order: 0,
            routine: routine
        )
        
        let tumblingSection = try await skillManagementService.createSection(
            name: "Tumbling",
            order: 1,
            routine: routine
        )
        
        // Add skills
        let stuntSkills = ["Extension", "Liberty", "Scale"]
        let tumblingSkills = ["Back Handspring", "Round Off", "Cartwheel"]
        
        for skillName in stuntSkills {
            _ = try await skillManagementService.createSkill(
                name: skillName,
                difficulty: "Level Appropriate",
                sectionName: "Stunts",
                routine: routine
            )
        }
        
        for skillName in tumblingSkills {
            _ = try await skillManagementService.createSkill(
                name: skillName,
                difficulty: "Level Appropriate",
                sectionName: "Tumbling",
                routine: routine
            )
        }
        
        // Then: Verify complete setup
        XCTAssertEqual(team.name, teamName)
        XCTAssertEqual(team.level, teamLevel)
        XCTAssertEqual(team.athletes?.count, 5)
        XCTAssertNotNil(team.routine)
        XCTAssertEqual(team.routine?.sections?.count, 2)
        XCTAssertEqual(team.routine?.skills?.count, 6)
        
        // Verify athletes
        let athletes = team.athletes?.allObjects as? [Athlete] ?? []
        XCTAssertEqual(athletes.count, 5)
        
        for athlete in athletes {
            XCTAssertNotNil(athlete.name)
            XCTAssertTrue(athleteNames.contains(athlete.name ?? ""))
        }
        
        // Verify routine structure
        let sections = team.routine?.sections?.allObjects as? [Section] ?? []
        XCTAssertEqual(sections.count, 2)
        
        let skills = team.routine?.skills?.allObjects as? [Skill] ?? []
        XCTAssertEqual(skills.count, 6)
        
        // Verify skill assignments
        let stuntSkillsInDB = skills.filter { $0.sectionName == "Stunts" }
        let tumblingSkillsInDB = skills.filter { $0.sectionName == "Tumbling" }
        
        XCTAssertEqual(stuntSkillsInDB.count, 3)
        XCTAssertEqual(tumblingSkillsInDB.count, 3)
    }
    
    // MARK: - Practice Session Workflow
    
    func testPracticeSessionWorkflow() async throws {
        // Given: A complete team setup
        let team = mockFactory.createCompleteTeam(name: "Practice Test Team")
        try context.save()
        
        // When: Creating practice sessions with performances
        let session1 = mockFactory.createPracticeSession(
            date: Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date(),
            focus: "Stunts",
            team: team
        )
        
        let session2 = mockFactory.createPracticeSession(
            date: Date(),
            focus: "Tumbling",
            team: team
        )
        
        // Add performances to sessions
        let athletes = team.athletes?.allObjects as? [Athlete] ?? []
        let skills = team.routine?.skills?.allObjects as? [Skill] ?? []
        
        // Session 1 performances
        for athlete in athletes.prefix(3) {
            for skill in skills.prefix(3) {
                _ = mockFactory.createSkillPerformance(
                    status: "Hit",
                    deductionValue: 0.0,
                    session: session1,
                    skill: skill,
                    athlete: athlete
                )
            }
        }
        
        // Session 2 performances (some with issues)
        for athlete in athletes.prefix(2) {
            for skill in skills.prefix(2) {
                let status = Bool.random() ? "Hit" : "Athlete Fall"
                let deduction = status == "Hit" ? 0.0 : 0.25
                
                _ = mockFactory.createSkillPerformance(
                    status: status,
                    deductionValue: deduction,
                    session: session2,
                    skill: skill,
                    athlete: athlete
                )
            }
        }
        
        try context.save()
        
        // Then: Verify practice data
        XCTAssertEqual(team.practiceSessions?.count, 3) // 1 from createCompleteTeam + 2 new ones
        
        let allSessions = team.practiceSessions?.allObjects as? [PracticeSession] ?? []
        XCTAssertEqual(allSessions.count, 3)
        
        // Verify session 1 performances
        let session1Performances = session1.performances?.allObjects as? [SkillPerformance] ?? []
        XCTAssertEqual(session1Performances.count, 9) // 3 athletes × 3 skills
        
        // Verify session 2 performances
        let session2Performances = session2.performances?.allObjects as? [SkillPerformance] ?? []
        XCTAssertEqual(session2Performances.count, 4) // 2 athletes × 2 skills
        
        // Verify performance data integrity
        for performance in session1Performances {
            XCTAssertEqual(performance.status, "Hit")
            XCTAssertEqual(performance.deductionValue, 0.0)
            XCTAssertNotNil(performance.session)
            XCTAssertNotNil(performance.skill)
            XCTAssertNotNil(performance.athlete)
        }
    }
    
    // MARK: - Analytics Integration
    
    func testAnalyticsIntegration() async throws {
        // Given: A team with practice data
        let team = mockFactory.createCompleteTeam(name: "Analytics Test Team")
        
        // Add multiple practice sessions with varied performance data
        let sessions = mockFactory.createPerformanceData(
            for: team,
            sessionCount: 5,
            performancesPerSession: 8
        )
        
        try context.save()
        
        // When: Generating analytics for athletes
        let athletes = team.athletes?.allObjects as? [Athlete] ?? []
        var profiles: [AthletePerformanceProfile] = []
        
        for athlete in athletes.prefix(3) {
            if let profile = await athleteAnalyticsService.generatePerformanceProfile(for: athlete) {
                profiles.append(profile)
            }
        }
        
        // Then: Verify analytics data
        XCTAssertEqual(profiles.count, 3)
        
        for profile in profiles {
            // Verify workload data
            XCTAssertTrue(profile.workload.totalSkills >= 0)
            XCTAssertTrue(profile.workload.stuntSkills >= 0)
            XCTAssertTrue(profile.workload.tumblingPasses >= 0)
            
            // Verify performance stats
            XCTAssertTrue(profile.performanceStats.totalAttempts >= 0)
            XCTAssertTrue(profile.performanceStats.totalHits >= 0)
            XCTAssertTrue(profile.performanceStats.totalDeductions >= 0)
            XCTAssertTrue(profile.performanceStats.overallHitRate >= 0)
            XCTAssertTrue(profile.performanceStats.overallHitRate <= 1)
            
            // Verify trends data
            XCTAssertNotNil(profile.trendsData.performanceOverTime)
            XCTAssertTrue(profile.trendsData.improvementTrend >= -1)
            XCTAssertTrue(profile.trendsData.improvementTrend <= 1)
            XCTAssertTrue(profile.trendsData.consistencyTrend >= 0)
            XCTAssertTrue(profile.trendsData.consistencyTrend <= 1)
            
            // Verify competitive metrics
            XCTAssertTrue(profile.competitiveMetrics.seasonAttempts >= 0)
            XCTAssertTrue(profile.competitiveMetrics.seasonHits >= 0)
            XCTAssertTrue(profile.competitiveMetrics.valorRating >= 0)
            XCTAssertTrue(profile.competitiveMetrics.clutchRating >= 0)
            XCTAssertTrue(profile.competitiveMetrics.versatilityScore >= 0)
            XCTAssertTrue(profile.competitiveMetrics.leadershipScore >= 0)
        }
    }
    
    // MARK: - Data Consistency Tests
    
    func testDataConsistencyAfterUpdates() async throws {
        // Given: A complete team setup
        let team = mockFactory.createCompleteTeam(name: "Consistency Test Team")
        try context.save()
        
        // When: Making various updates
        let originalAthleteCount = team.athletes?.count ?? 0
        let originalSkillCount = team.routine?.skills?.count ?? 0
        
        // Add new athlete
        let newAthlete = mockFactory.createAthlete(name: "New Athlete", team: team)
        
        // Add new skill
        let newSkill = mockFactory.createSkill(name: "New Skill", routine: team.routine)
        
        // Update team name
        team.name = "Updated Team Name"
        
        try context.save()
        
        // Then: Verify consistency
        XCTAssertEqual(team.athletes?.count, originalAthleteCount + 1)
        XCTAssertEqual(team.routine?.skills?.count, originalSkillCount + 1)
        XCTAssertEqual(team.name, "Updated Team Name")
        
        // Verify relationships are maintained
        XCTAssertEqual(newAthlete.team?.name, "Updated Team Name")
        XCTAssertEqual(newSkill.routine?.team?.name, "Updated Team Name")
        
        // Verify cascade deletes work
        let athletes = team.athletes?.allObjects as? [Athlete] ?? []
        let skills = team.routine?.skills?.allObjects as? [Skill] ?? []
        
        for athlete in athletes {
            XCTAssertEqual(athlete.team?.objectID, team.objectID)
        }
        
        for skill in skills {
            XCTAssertEqual(skill.routine?.objectID, team.routine?.objectID)
        }
    }
    
    // MARK: - Performance Tests
    
    func testLargeDataSetPerformance() async throws {
        // Given: A large dataset
        let team = mockFactory.createCompleteTeam(
            name: "Performance Test Team",
            athleteCount: 20,
            skillCount: 50,
            sessionCount: 10
        )
        
        // Add many practice sessions
        let sessions = mockFactory.createPerformanceData(
            for: team,
            sessionCount: 20,
            performancesPerSession: 50
        )
        
        try context.save()
        
        // When: Performing analytics operations
        let startTime = CFAbsoluteTimeGetCurrent()
        
        let athletes = team.athletes?.allObjects as? [Athlete] ?? []
        var profiles: [AthletePerformanceProfile] = []
        
        for athlete in athletes.prefix(5) {
            if let profile = await athleteAnalyticsService.generatePerformanceProfile(for: athlete) {
                profiles.append(profile)
            }
        }
        
        let endTime = CFAbsoluteTimeGetCurrent()
        let executionTime = endTime - startTime
        
        // Then: Verify performance is acceptable
        XCTAssertLessThan(executionTime, 5.0) // Should complete within 5 seconds
        XCTAssertEqual(profiles.count, 5)
        
        // Verify data integrity
        for profile in profiles {
            XCTAssertTrue(profile.performanceStats.totalAttempts > 0)
            XCTAssertTrue(profile.performanceStats.overallHitRate >= 0)
            XCTAssertTrue(profile.performanceStats.overallHitRate <= 1)
        }
    }
    
    // MARK: - Error Handling Tests
    
    func testErrorHandlingInWorkflow() async throws {
        // Given: Invalid data scenarios
        
        // Test creating team with invalid data
        do {
            _ = try await teamDataService.createTeam(name: "", level: -1)
            XCTFail("Should have thrown error for invalid team data")
        } catch {
            // Expected error
            XCTAssertTrue(error is NSError)
        }
        
        // Test adding athlete to non-existent team
        do {
            let team = Team(context: context)
            team.id = UUID()
            team.name = "Test Team"
            
            _ = try await teamDataService.addAthlete(to: team, name: "")
            XCTFail("Should have thrown error for invalid athlete data")
        } catch {
            // Expected error
            XCTAssertTrue(error is NSError)
        }
        
        // Test creating skill without routine
        do {
            _ = try await skillManagementService.createSkill(
                name: "",
                difficulty: "Invalid",
                sectionName: nil,
                routine: nil
            )
            XCTFail("Should have thrown error for invalid skill data")
        } catch {
            // Expected error
            XCTAssertTrue(error is NSError)
        }
    }
}
