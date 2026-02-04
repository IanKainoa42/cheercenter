//
//  AthleteValidationTests.swift
//  CheerCenterTests
//

import CoreData
import XCTest
@testable import CheerCenter

@MainActor
final class AthleteValidationTests: XCTestCase {
    var testContext: NSManagedObjectContext!
    var testStack: SharedTestCoreDataStack!
    var service: AthleteCRUDService!
    var viewModel: AthleteViewModel!
    var team: Team!

    override func setUp() {
        super.setUp()
        testStack = SharedTestCoreDataStack.shared
        testContext = testStack.managedObjectContext
        try? testStack.clearAllData()

        team = testStack.createTestTeam(name: "Test Team")
        try? testContext.save()

        service = AthleteCRUDService(context: testContext)
        viewModel = AthleteViewModel(coreDataService: BaseCoreDataService(context: testContext))
        viewModel.setTeam(team)
    }

    override func tearDown() {
        testContext?.reset()
        try? testStack.clearAllData()
        service = nil
        viewModel = nil
        team = nil
        testContext = nil
        super.tearDown()
    }

    // MARK: - Service Validation Tests

    func test_Service_EmptyName_ShouldThrowInvalidName() async {
        do {
            _ = try await service.addAthlete(name: "", to: team)
            XCTFail("Should have thrown invalidName")
        } catch let error as AthleteError {
            XCTAssertEqual(error, .invalidName)
        } catch {
            XCTFail("Wrong error type: \(error)")
        }
    }

    func test_Service_WhitespaceName_ShouldThrowInvalidName() async {
        do {
            _ = try await service.addAthlete(name: "   ", to: team)
            XCTFail("Should have thrown invalidName")
        } catch let error as AthleteError {
            XCTAssertEqual(error, .invalidName)
        } catch {
            XCTFail("Wrong error type: \(error)")
        }
    }

    func test_Service_ForbiddenName_Athlete_ShouldThrowForbiddenName() async {
        do {
            _ = try await service.addAthlete(name: "Athlete", to: team)
            XCTFail("Should have thrown forbiddenName")
        } catch let error as AthleteError {
            XCTAssertEqual(error, .forbiddenName)
        } catch {
            XCTFail("Wrong error type: \(error)")
        }
    }

    func test_Service_ForbiddenName_NewAthlete_ShouldThrowForbiddenName() async {
        do {
            _ = try await service.addAthlete(name: "New Athlete", to: team)
            XCTFail("Should have thrown forbiddenName")
        } catch let error as AthleteError {
            XCTAssertEqual(error, .forbiddenName)
        } catch {
            XCTFail("Wrong error type: \(error)")
        }
    }

    func test_Service_ForbiddenName_CaseInsensitive_ShouldThrowForbiddenName() async {
        do {
            _ = try await service.addAthlete(name: "athlete", to: team)
            XCTFail("Should have thrown forbiddenName")
        } catch let error as AthleteError {
            XCTAssertEqual(error, .forbiddenName)
        } catch {
            XCTFail("Wrong error type: \(error)")
        }
    }

    // MARK: - ViewModel Validation Tests

    func test_ViewModel_EmptyName_CanSubmit_ShouldBeFalse() {
        viewModel.newAthleteName = ""
        XCTAssertFalse(viewModel.canSubmitAthlete)
    }

    func test_ViewModel_WhitespaceName_CanSubmit_ShouldBeFalse() {
        viewModel.newAthleteName = "   "
        XCTAssertFalse(viewModel.canSubmitAthlete)
    }

    func test_ViewModel_ForbiddenName_Athlete_CanSubmit_ShouldBeFalse() {
        viewModel.newAthleteName = "Athlete"
        XCTAssertFalse(viewModel.canSubmitAthlete)
    }

    func test_ViewModel_ForbiddenName_NewAthlete_CanSubmit_ShouldBeFalse() {
        viewModel.newAthleteName = "New Athlete"
        XCTAssertFalse(viewModel.canSubmitAthlete)
    }

    func test_ViewModel_ValidName_CanSubmit_ShouldBeTrue() {
        viewModel.newAthleteName = "Jane Doe"
        XCTAssertTrue(viewModel.canSubmitAthlete)
    }
}
