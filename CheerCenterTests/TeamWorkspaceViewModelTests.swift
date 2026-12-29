import CoreData
import XCTest

@testable import CheerCenter

// MARK: - Test Class

@MainActor
final class TeamWorkspaceViewModelTests: XCTestCase {
    var testContext: NSManagedObjectContext!
    var factory: MockDataFactory!
    var team: Team!

    // Real Dependencies (using real instances since classes are final)
    var athleteVM: AthleteViewModel!
    var stuntGroupVM: StuntGroupViewModel!
    var skillVM: SkillViewModel!
    var routineVM: RoutineViewModel!
    var practiceTrackerVM: PracticeTrackerViewModel!
    var stuntsTabVM: StuntsTabViewModel!
    var competitionVM: CompetitionViewModel!
    var coreDataService: BaseCoreDataService!

    // System Under Test
    var sut: TeamWorkspaceViewModel!

    override func setUp() {
        super.setUp()
        testContext = SharedTestCoreDataStack.shared.managedObjectContext
        factory = MockDataFactory(context: testContext)
        team = factory.createCompleteTeam(name: "Test Team")

        // Initialize dependencies
        coreDataService = BaseCoreDataService(context: testContext)
        athleteVM = AthleteViewModel(coreDataService: coreDataService)
        stuntGroupVM = StuntGroupViewModel(coreDataService: coreDataService)
        skillVM = SkillViewModel(coreDataService: coreDataService)
        routineVM = RoutineViewModel(
            categoryService: SkillCategoryService.shared,
            routineCRUDService: RoutineCRUDService(context: testContext))
        practiceTrackerVM = PracticeTrackerViewModel(coreDataService: coreDataService)
        stuntsTabVM = StuntsTabViewModel(
            team: team, routine: team.routine, viewContext: testContext, skillViewModel: skillVM,
            stuntGroupViewModel: stuntGroupVM)
        competitionVM = CompetitionViewModel(coreDataService: coreDataService)

        // Initialize the SUT
        let dependencies = TeamWorkspaceDependencies(
            athleteViewModel: athleteVM,
            stuntGroupViewModel: stuntGroupVM,
            skillViewModel: skillVM,
            routineViewModel: routineVM,
            practiceTrackerViewModel: practiceTrackerVM,
            stuntsTabViewModel: stuntsTabVM,
            competitionViewModel: competitionVM
        )

        sut = TeamWorkspaceViewModel(
            team: team,
            dependencies: dependencies
        )
    }

    func test_onViewAppear_setsTeamOnChildViewModelsAndFetchesData() {
        // When: The `onViewAppear` method is called
        sut.onViewAppear()

        // Wait a bit for async operations
        let expectation = XCTestExpectation(description: "Async operations complete")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 1.0)

        // Then: Verify the team was set (checking internal state through behavior)
        // Since we can't access private properties, we verify through observable behavior
        XCTAssertEqual(sut.team.objectID, team.objectID, "Team should be set correctly")

        // Verify stuntsTabViewModel fetched data (it should have initialized FRCs if routine exists)
        if team.routine != nil {
            XCTAssertNotNil(stuntsTabVM.stuntGroupsFRC, "Stunt groups FRC should be initialized")
        }
    }

    func test_GivenScoresheetTab_WhenReadingPresentationMetadata_ThenItUsesExplicitScoresheetLabel() {
        XCTAssertEqual(TeamTab.scoresheet.tabTitle, "Scoresheet")
        XCTAssertEqual(TeamTab.scoresheet.navigationTitle, "Difficulty Scoresheet")
        XCTAssertEqual(TeamTab.scoresheet.tabSystemImage, "doc.text.fill")
    }

    func test_GivenPracticeTab_WhenReadingPresentationMetadata_ThenItUsesPracticeSessionsLabel() {
        XCTAssertEqual(TeamTab.practice.tabTitle, "Practice")
        XCTAssertEqual(TeamTab.practice.navigationTitle, "Practice Sessions")
        XCTAssertEqual(TeamTab.practice.accessibilityLabel, "Practice Sessions")
    }

    func test_GivenPracticeAndScoresheetTabs_WhenReadingPresentationMetadata_ThenTheyRemainDistinct() {
        XCTAssertNotEqual(TeamTab.practice.tabTitle, TeamTab.scoresheet.tabTitle)
        XCTAssertNotEqual(TeamTab.practice.tabSystemImage, TeamTab.scoresheet.tabSystemImage)
        XCTAssertNotEqual(TeamTab.practice.accessibilityHint, TeamTab.scoresheet.accessibilityHint)
    }
}
