// swiftlint:disable force_try force_unwrapping force_cast
//
//  AthleteCRUDServiceTests.swift
//  CheerCenterTests
//
//  Created by Ian Richardson on 1/21/26.
//

import CoreData
import XCTest

@testable import CheerCenter

/// Tests for AthleteCRUDService covering athlete creation, deletion, and validation
@MainActor
final class AthleteCRUDServiceTests: XCTestCase {
    var testContext: NSManagedObjectContext!
    var testStack: SharedTestCoreDataStack!
    var sut: AthleteCRUDService!
    var team: Team!

    override func setUp() {
        super.setUp()
        testStack = SharedTestCoreDataStack.shared
        testContext = testStack.managedObjectContext
        try? testStack.clearAllData()

        sut = AthleteCRUDService(context: testContext)
        team = testStack.createTestTeam(name: "Test Team")
        try? testContext.save()
    }

    override func tearDown() {
        testContext?.reset()
        try? testStack.clearAllData()
        sut = nil
        team = nil
        testContext = nil
        super.tearDown()
    }

    // MARK: - Add Athlete Tests

    func test_GivenValidName_WhenAddingAthlete_ThenAthleteIsCreated() async throws {
        // Given
        let athleteName = "Jane Doe"

        // When
        let athlete = try await sut.addAthlete(name: athleteName, to: team)

        // Then
        XCTAssertNotNil(athlete)
        XCTAssertEqual(athlete.name, athleteName)
        XCTAssertEqual(athlete.team, team)
        XCTAssertNotNil(athlete.id)
    }

    func test_GivenNameWithWhitespace_WhenAddingAthlete_ThenNameIsTrimmed() async throws {
        // Given
        let athleteName = "  Jane Doe  "

        // When
        let athlete = try await sut.addAthlete(name: athleteName, to: team)

        // Then
        XCTAssertEqual(athlete.name, "Jane Doe")
    }

    func test_GivenEmptyName_WhenAddingAthlete_ThenInvalidNameErrorIsThrown() async {
        // Given
        let emptyName = ""

        // When/Then
        do {
            _ = try await sut.addAthlete(name: emptyName, to: team)
            XCTFail("Expected AthleteError.invalidName to be thrown")
        } catch let error as AthleteError {
            XCTAssertEqual(error, AthleteError.invalidName)
        } catch {
            XCTFail("Unexpected error type: \(error)")
        }
    }

    func test_GivenWhitespaceOnlyName_WhenAddingAthlete_ThenInvalidNameErrorIsThrown() async {
        // Given
        let whitespaceOnlyName = "   "

        // When/Then
        do {
            _ = try await sut.addAthlete(name: whitespaceOnlyName, to: team)
            XCTFail("Expected AthleteError.invalidName to be thrown")
        } catch let error as AthleteError {
            XCTAssertEqual(error, AthleteError.invalidName)
        } catch {
            XCTFail("Unexpected error type: \(error)")
        }
    }

    func test_GivenDuplicateName_WhenAddingAthlete_ThenDuplicateNameErrorIsThrown() async throws {
        // Given
        let athleteName = "Jane Doe"
        _ = try await sut.addAthlete(name: athleteName, to: team)

        // When/Then
        do {
            _ = try await sut.addAthlete(name: athleteName, to: team)
            XCTFail("Expected AthleteError.duplicateName to be thrown")
        } catch let error as AthleteError {
            XCTAssertEqual(error, AthleteError.duplicateName)
        } catch {
            XCTFail("Unexpected error type: \(error)")
        }
    }

    func test_GivenDuplicateNameDifferentCase_WhenAddingAthlete_ThenDuplicateNameErrorIsThrown() async throws {
        // Given
        _ = try await sut.addAthlete(name: "Jane Doe", to: team)

        // When/Then
        do {
            _ = try await sut.addAthlete(name: "JANE DOE", to: team)
            XCTFail("Expected AthleteError.duplicateName to be thrown")
        } catch let error as AthleteError {
            XCTAssertEqual(error, AthleteError.duplicateName)
        } catch {
            XCTFail("Unexpected error type: \(error)")
        }
    }

    func test_GivenSameNameDifferentTeam_WhenAddingAthlete_ThenAthleteIsCreated() async throws {
        // Given
        let athleteName = "Jane Doe"
        _ = try await sut.addAthlete(name: athleteName, to: team)

        let team2 = testStack.createTestTeam(name: "Team 2")
        try testContext.save()

        // When
        let athlete = try await sut.addAthlete(name: athleteName, to: team2)

        // Then
        XCTAssertNotNil(athlete)
        XCTAssertEqual(athlete.name, athleteName)
        XCTAssertEqual(athlete.team, team2)
    }

    func test_GivenMultipleAthletes_WhenAddingAthletes_ThenAllAreCreated() async throws {
        // Given
        let names = ["Alice", "Bob", "Charlie", "Diana"]

        // When
        var athletes: [Athlete] = []
        for name in names {
            let athlete = try await sut.addAthlete(name: name, to: team)
            athletes.append(athlete)
        }

        // Then
        XCTAssertEqual(athletes.count, 4)
        XCTAssertEqual(team.athletes?.count, 4)

        let athleteNames = athletes.compactMap { $0.name }.sorted()
        XCTAssertEqual(athleteNames, names.sorted())
    }


    func test_GivenCount_WhenAddingPlaceholderAthletes_ThenCreatesNumberedUniqueAthletes() async throws {
        // Given
        _ = try await sut.addAthlete(name: "Athlete 1", to: team)

        // When
        let placeholders = try await sut.addPlaceholderAthletes(count: 2, to: team)

        // Then
        XCTAssertEqual(placeholders.count, 2)
        let names = placeholders.compactMap(\.name).sorted()
        XCTAssertEqual(names, ["Athlete 2", "Athlete 3"])
    }

    func test_GivenZeroCount_WhenAddingPlaceholderAthletes_ThenReturnsEmptyArray() async throws {
        // When
        let placeholders = try await sut.addPlaceholderAthletes(count: 0, to: team)

        // Then
        XCTAssertTrue(placeholders.isEmpty)
        XCTAssertEqual(team.athletes?.count, 0)
    }

    // MARK: - Delete Athlete Tests

    func test_GivenExistingAthlete_WhenDeleting_ThenAthleteIsRemoved() async throws {
        // Given
        let athlete = try await sut.addAthlete(name: "Jane Doe", to: team)
        let athleteId = try XCTUnwrap(athlete.id, "Athlete should have an id after creation")
        XCTAssertEqual(team.athletes?.count, 1)

        // When
        try await sut.deleteAthlete(athlete)

        // Then - verify athlete is deleted
        let fetchRequest = NSFetchRequest<Athlete>(entityName: "Athlete")
        fetchRequest.predicate = NSPredicate(format: "id == %@", athleteId as CVarArg)
        let results = try testContext.fetch(fetchRequest)
        XCTAssertTrue(results.isEmpty, "Athlete should be deleted from the context")
    }

    func test_GivenMultipleAthletes_WhenDeletingOne_ThenOthersRemain() async throws {
        // Given
        let athlete1 = try await sut.addAthlete(name: "Alice", to: team)
        let athlete2 = try await sut.addAthlete(name: "Bob", to: team)
        _ = try await sut.addAthlete(name: "Charlie", to: team)

        // Refresh the context to see the changes
        testContext.refresh(team, mergeChanges: true)
        XCTAssertEqual(team.athletes?.count, 3)

        // When
        try await sut.deleteAthlete(athlete1)

        // Then
        testContext.refresh(team, mergeChanges: true)

        // Verify Bob is still there
        let bobId = try XCTUnwrap(athlete2.id, "Athlete should have an id after creation")
        let bobFetch = NSFetchRequest<Athlete>(entityName: "Athlete")
        bobFetch.predicate = NSPredicate(format: "id == %@", bobId as CVarArg)
        let bobResults = try testContext.fetch(bobFetch)
        XCTAssertEqual(bobResults.count, 1, "Bob should still exist")
    }

    // MARK: - Edge Cases

    func test_GivenSpecialCharactersInName_WhenAddingAthlete_ThenAthleteIsCreated() async throws {
        // Given
        let specialName = "María José O'Connor-Smith"

        // When
        let athlete = try await sut.addAthlete(name: specialName, to: team)

        // Then
        XCTAssertEqual(athlete.name, specialName)
    }

    func test_GivenVeryLongName_WhenAddingAthlete_ThenAthleteIsCreated() async throws {
        // Given
        let longName = String(repeating: "A", count: 200)

        // When
        let athlete = try await sut.addAthlete(name: longName, to: team)

        // Then
        XCTAssertEqual(athlete.name, longName)
    }

    func test_GivenUnicodeEmoji_WhenAddingAthlete_ThenAthleteIsCreated() async throws {
        // Given
        let emojiName = "Sarah 🌟 Champion"

        // When
        let athlete = try await sut.addAthlete(name: emojiName, to: team)

        // Then
        XCTAssertEqual(athlete.name, emojiName)
    }
}
