import CoreData
import XCTest

@testable import CheerCenter

@MainActor
final class CompetitionViewModelTests: XCTestCase {
    var sut: CompetitionViewModel!
    var coreDataService: BaseCoreDataService!
    var testContext: NSManagedObjectContext!

    override func setUp() {
        super.setUp()
        testContext = SharedTestCoreDataStack.shared.managedObjectContext
        coreDataService = BaseCoreDataService(context: testContext)
        sut = CompetitionViewModel(coreDataService: coreDataService)
    }

    override func tearDown() {
        sut = nil
        coreDataService = nil
        testContext = nil
        super.tearDown()
    }

    func test_initialState() {
        XCTAssertFalse(sut.showingAddCompetition)
        XCTAssertNil(sut.selectedCompetition)
        XCTAssertNil(sut.competitionPendingDeletion)
        XCTAssertFalse(sut.showingDeleteAlert)
        // showingCompetitionDetail should be gone, so checking for its absence is done by not referencing it (compilation check)
    }

    func test_prepareForNewCompetition_resetsFormAndShowsSheet() {
        sut.prepareForNewCompetition()
        XCTAssertTrue(sut.showingAddCompetition)
        XCTAssertNil(sut.selectedCompetition)
    }
}
