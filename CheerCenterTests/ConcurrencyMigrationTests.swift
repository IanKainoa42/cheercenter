//
//  ConcurrencyMigrationTests.swift
//  CheerCenterTests
//
//  Created by Ian Richardson on 10/5/25.
//

import XCTest
import CoreData
@testable import CheerCenter

/// Tests to ensure concurrency migration from DispatchQueue to async/await is working correctly
final class ConcurrencyMigrationTests: XCTestCase {
    
    var persistenceController: PersistenceController!
    var context: NSManagedObjectContext!
    
    override func setUpWithError() throws {
        try super.setUpWithError()
        persistenceController = PersistenceController(inMemory: true)
        context = persistenceController.container.viewContext
    }
    
    override func tearDownWithError() throws {
        persistenceController = nil
        context = nil
        try super.tearDownWithError()
    }
    
    // MARK: - OfficialSkillsData Concurrency Tests
    
    func testOfficialSkillsDataAsyncLoading() async throws {
        // Given
        let skillsData = OfficialSkillsData.shared
        
        // When
        let allSkills = await withCheckedContinuation { continuation in
            skillsData.loadAllSkillsAsync { skills in
                continuation.resume(returning: skills)
            }
        }
        
        // Then
        XCTAssertFalse(allSkills.isEmpty, "Should load skills asynchronously")
        XCTAssertTrue(Thread.isMainThread, "Completion should be called on main thread")
    }
    
    func testOfficialSkillsDataLevelLoading() async throws {
        // Given
        let skillsData = OfficialSkillsData.shared
        let testLevel = "Level 1"
        
        // When
        let levelSkills = await withCheckedContinuation { continuation in
            skillsData.loadSkillsForLevelAsync(testLevel) { skills in
                continuation.resume(returning: skills)
            }
        }
        
        // Then
        XCTAssertFalse(levelSkills.isEmpty, "Should load level skills asynchronously")
        XCTAssertTrue(Thread.isMainThread, "Completion should be called on main thread")
    }
    
    func testOfficialSkillsDataCancellation() async throws {
        // Given
        let skillsData = OfficialSkillsData.shared
        
        // When
        let task = Task {
            await withCheckedContinuation { continuation in
                skillsData.loadAllSkillsAsync { skills in
                    continuation.resume(returning: skills)
                }
            }
        }
        
        // Cancel the task
        task.cancel()
        
        // Then
        do {
            _ = try await task.value
            XCTFail("Task should have been cancelled")
        } catch {
            XCTAssertTrue(error is CancellationError, "Should throw cancellation error")
        }
    }
    
    // MARK: - PracticeAnalytics Concurrency Tests
    
    func testPracticeAnalyticsAsyncCalculation() async throws {
        // Given
        let team = Team(context: context)
        team.name = "Test Team"
        
        let session = PracticeSession(context: context)
        session.team = team
        session.date = Date()
        
        // Create some performance records
        for i in 0..<10 {
            let record = PerformanceRecord(context: context)
            record.session = session
            record.skillName = "Test Skill \(i)"
            record.attempted = true
            record.hit = i % 2 == 0
            record.deduction = Double(i) * 0.1
        }
        
        try context.save()
        
        // When
        let analytics = await PracticeAnalytics.totalsAsync(for: [session])
        
        // Then
        XCTAssertEqual(analytics.attempts, 10, "Should calculate correct number of attempts")
        XCTAssertTrue(analytics.hitRate >= 0.0 && analytics.hitRate <= 1.0, "Hit rate should be valid")
    }
    
    func testPracticeAnalyticsMemoryOptimization() async throws {
        // Given
        let team = Team(context: context)
        team.name = "Test Team"
        
        var sessions: [PracticeSession] = []
        
        // Create many sessions to test memory optimization
        for i in 0..<100 {
            let session = PracticeSession(context: context)
            session.team = team
            session.date = Date().addingTimeInterval(TimeInterval(i * 86400)) // One day apart
            
            // Create performance records for each session
            for j in 0..<5 {
                let record = PerformanceRecord(context: context)
                record.session = session
                record.skillName = "Test Skill \(j)"
                record.attempted = true
                record.hit = j % 2 == 0
                record.deduction = Double(j) * 0.1
            }
            
            sessions.append(session)
        }
        
        try context.save()
        
        // When
        let startTime = CFAbsoluteTimeGetCurrent()
        let analytics = await PracticeAnalytics.totalsAsync(for: sessions)
        let endTime = CFAbsoluteTimeGetCurrent()
        
        // Then
        XCTAssertEqual(analytics.attempts, 500, "Should calculate correct total attempts")
        XCTAssertLessThan(endTime - startTime, 5.0, "Should complete within reasonable time")
    }
    
    // MARK: - Memory Optimizer Tests
    
    func testMemoryOptimizerChunkProcessing() async throws {
        // Given
        let largeArray = Array(0..<1000)
        let chunkSize = 50
        
        // When
        let processedChunks = await MemoryOptimizer.processInChunksAsync(
            largeArray,
            chunkSize: chunkSize
        ) { chunk in
            // Simple processing: return chunk size
            return chunk.count
        }
        
        // Then
        let totalProcessed = processedChunks.reduce(0, +)
        XCTAssertEqual(totalProcessed, 1000, "Should process all elements")
        XCTAssertEqual(processedChunks.count, 20, "Should create correct number of chunks")
    }
    
    func testMemoryOptimizerEmptyArray() async throws {
        // Given
        let emptyArray: [Int] = []
        
        // When
        let result = await MemoryOptimizer.processInChunksAsync(
            emptyArray,
            chunkSize: 10
        ) { chunk in
            return chunk.count
        }
        
        // Then
        XCTAssertTrue(result.isEmpty, "Should handle empty array")
    }
    
    func testMemoryOptimizerSingleChunk() async throws {
        // Given
        let smallArray = Array(0..<5)
        
        // When
        let result = await MemoryOptimizer.processInChunksAsync(
            smallArray,
            chunkSize: 10
        ) { chunk in
            return chunk.map { $0 * 2 }
        }
        
        // Then
        let flattened = result.flatMap { $0 }
        XCTAssertEqual(flattened, [0, 2, 4, 6, 8], "Should process single chunk correctly")
    }
    
    // MARK: - Task Cancellation Tests
    
    func testTaskCancellationHandling() async throws {
        // Given
        var wasCancelled = false
        
        // When
        let task = Task {
            try await Task.sleep(nanoseconds: 100_000_000) // 0.1 seconds
            if Task.isCancelled {
                wasCancelled = true
                throw CancellationError()
            }
            return "Success"
        }
        
        // Cancel after a short delay
        Task {
            try await Task.sleep(nanoseconds: 50_000_000) // 0.05 seconds
            task.cancel()
        }
        
        // Then
        do {
            _ = try await task.value
            XCTFail("Task should have been cancelled")
        } catch {
            XCTAssertTrue(error is CancellationError, "Should throw cancellation error")
            XCTAssertTrue(wasCancelled, "Should detect cancellation")
        }
    }
    
    // MARK: - MainActor Tests
    
    func testMainActorIsolation() async throws {
        // Given
        let expectation = XCTestExpectation(description: "MainActor isolation")
        
        // When
        Task {
            await MainActor.run {
                XCTAssertTrue(Thread.isMainThread, "Should be on main thread")
                expectation.fulfill()
            }
        }
        
        // Then
        await fulfillment(of: [expectation], timeout: 1.0)
    }
    
    func testBackgroundTaskExecution() async throws {
        // Given
        let expectation = XCTestExpectation(description: "Background execution")
        
        // When
        Task.detached {
            XCTAssertFalse(Thread.isMainThread, "Should be on background thread")
            await MainActor.run {
                XCTAssertTrue(Thread.isMainThread, "Should be on main thread after MainActor.run")
                expectation.fulfill()
            }
        }
        
        // Then
        await fulfillment(of: [expectation], timeout: 1.0)
    }
}
