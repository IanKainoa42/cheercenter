import XCTest
import CoreData
@testable import CheerCenter

// MARK: - Mock ViewModels for Testing

@MainActor
class MockAthleteViewModel: AthleteViewModel {
    var setTeamCalled = false
    var receivedTeam: Team?

    override func setTeam(_ team: Team?) {
        super.setTeam(team)
        setTeamCalled = true
        receivedTeam = team
    }
}

@MainActor
class MockStuntGroupViewModel: StuntGroupViewModel {
    var setTeamCalled = false
    var receivedTeam: Team?

    override func setTeam(_ team: Team?) {
        super.setTeam(team)
        setTeamCalled = true
        receivedTeam = team
    }
}

@MainActor
class MockStuntsTabViewModel: StuntsTabViewModel {
    var fetchDataCallCount = 0

    override func fetchData() {
        // Override to prevent actual data fetching and just record the call
        fetchDataCallCount += 1
    }
}

// MARK: - Test Class

@MainActor
final class TeamWorkspaceViewModelTests: XCTestCase {

    var testContext: NSManagedObjectContext!
    var factory: MockDataFactory!
    var team: Team!

    // Mocks
    var mockAthleteVM: MockAthleteViewModel!
    var mockStuntGroupVM: MockStuntGroupViewModel!
    var mockStuntsTabVM: MockStuntsTabViewModel!
    
    // Real Dependencies (can also be mocked if needed)
    var skillVM: SkillViewModel!
    var routineVM: RoutineViewModel!
    var practiceTrackerVM: PracticeTrackerViewModel!
    var coreDataService: BaseCoreDataService!

    // System Under Test
    var sut: TeamWorkspaceViewModel!

    override func setUp() {
        super.setUp()
        testContext = SharedTestCoreDataStack.shared.managedObjectContext
        factory = MockDataFactory(context: testContext)
        team = factory.createCompleteTeam(name: "Test Team")

        // Initialize mocks and other dependencies
        coreDataService = BaseCoreDataService(context: testContext)
        mockAthleteVM = MockAthleteViewModel(coreDataService: coreDataService)
        mockStuntGroupVM = MockStuntGroupViewModel(coreDataService: coreDataService)
        skillVM = SkillViewModel(coreDataService: coreDataService)
        routineVM = RoutineViewModel(coreDataService: coreDataService, categoryService: CategoryService.shared, routineCRUDService: RoutineCRUDService(context: testContext))
        practiceTrackerVM = PracticeTrackerViewModel(coreDataService: coreDataService)
        mockStuntsTabVM = MockStuntsTabViewModel(team: team, routine: team.routine, viewContext: testContext, skillViewModel: skillVM, stuntGroupViewModel: mockStuntGroupVM)

        // Initialize the SUT with mocks
        sut = TeamWorkspaceViewModel(
            team: team,
            coreDataService: coreDataService,
            athleteViewModel: mockAthleteVM,
            stuntGroupViewModel: mockStuntGroupVM,
            skillViewModel: skillVM,
            routineViewModel: routineVM,
            practiceTrackerViewModel: practiceTrackerVM,
            stuntsTabViewModel: mockStuntsTabVM
        )
    }

    func test_onViewAppear_setsTeamOnChildViewModelsAndFetchesData() {
        // When: The `onViewAppear` method is called
        sut.onViewAppear()

        // Then: The appropriate methods on the child view models should be called
        XCTAssertTrue(mockAthleteVM.setTeamCalled, "onViewAppear should call setTeam on AthleteViewModel")
        XCTAssertEqual(mockAthleteVM.receivedTeam?.objectID, team.objectID)
        
        XCTAssertTrue(mockStuntGroupVM.setTeamCalled, "onViewAppear should call setTeam on StuntGroupViewModel")
        XCTAssertEqual(mockStuntGroupVM.receivedTeam?.objectID, team.objectID)
        
        XCTAssertEqual(mockStuntsTabVM.fetchDataCallCount, 1, "onViewAppear should call fetchData on StuntsTabViewModel")
    }
}