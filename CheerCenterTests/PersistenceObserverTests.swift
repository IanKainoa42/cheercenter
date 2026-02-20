//
//  PersistenceObserverTests.swift
//  CheerCenterTests
//
//  Created by Ian Richardson on 2/18/26.
//

import CoreData
import XCTest

@testable import CheerCenter

/// Tests for the PersistenceController observer lifecycle fix.
/// Verifies that background context saves merge into the view context correctly.
final class PersistenceObserverTests: XCTestCase {
    // MARK: - Background Save Merge

    func test_GivenBackgroundSave_WhenContextSaves_ThenViewContextMergesChanges() {
        // Given
        let controller = PersistenceController(inMemory: true)
        let viewContext = controller.container.viewContext
        let backgroundContext = controller.container.newBackgroundContext()

        let expectation = XCTestExpectation(description: "Background save merges to viewContext")

        // When: Create a team on the background context and save
        backgroundContext.performAndWait {
            let team = Team(context: backgroundContext)
            team.id = UUID()
            team.name = "Observer Test Team"
            team.level = 1
            team.createdDate = Date()
            team.division = "Premier"
            team.sizeClass = "Large"
            team.tier = "Elite"
            try? backgroundContext.save()
        }

        // Allow merge notification to propagate
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            expectation.fulfill()
        }

        wait(for: [expectation], timeout: 2.0)

        // Then: Fetch on viewContext and verify the team exists
        let request: NSFetchRequest<Team> = Team.fetchRequest()
        request.predicate = NSPredicate(format: "name == %@", "Observer Test Team")
        let results = try? viewContext.fetch(request)
        XCTAssertEqual(results?.count, 1, "Background-saved team should be visible on viewContext")
    }

    // MARK: - Observer Token Storage

    func test_GivenPersistenceController_WhenInitialized_ThenObserverTokenIsStored() {
        // Given/When
        let controller = PersistenceController(inMemory: true)

        // Then: Use Mirror to verify the notificationObservers array is non-empty
        let mirror = Mirror(reflecting: controller)
        let observersProperty = mirror.children.first { $0.label == "notificationObservers" }
        XCTAssertNotNil(observersProperty, "Should have notificationObservers property")

        if let observers = observersProperty?.value as? [NSObjectProtocol] {
            XCTAssertGreaterThan(
                observers.count,
                0,
                "notificationObservers should contain at least one stored observer token"
            )
        }
    }
}
