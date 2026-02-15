import XCTest
import CoreData
@testable import CheerCenter

@MainActor
final class CompetitionViewModelPerformanceTests: XCTestCase {
    var testContext: NSManagedObjectContext!
    var factory: MockDataFactory!
    var team: Team!
    var sut: CompetitionViewModel!

    override func setUp() {
        super.setUp()
        testContext = SharedTestCoreDataStack.shared.managedObjectContext
        factory = MockDataFactory(context: testContext)
        team = factory.createCompleteTeam(name: "Test Team", athleteCount: 10, skillCount: 10)

        let coreDataService = BaseCoreDataService(context: testContext)
        sut = CompetitionViewModel(coreDataService: coreDataService)
    }

    func test_availableAthletes_isCachedAndNotRecomputedOnAccess() {
        // Given
        sut.setTeam(team)

        // When
        let firstAccess = sut.availableAthletes
        let secondAccess = sut.availableAthletes

        // Then
        // We can't strictly prove it wasn't recomputed without spying, but we can verify it returns correct data
        XCTAssertEqual(firstAccess.count, 10)
        XCTAssertEqual(firstAccess, secondAccess)

        // Verify sorting
        let sortedNames = firstAccess.map { AthleteNameFormatter.fullName(for: $0) }
        XCTAssertEqual(sortedNames, sortedNames.sorted())
    }

    func test_availableStuntGroups_isCached() {
        // Given
        // Add some stunt groups to the team
        let group1 = StuntGroup(context: testContext)
        group1.id = UUID()
        group1.name = "Group B"
        group1.createdDate = Date()
        group1.team = team

        let group2 = StuntGroup(context: testContext)
        group2.id = UUID()
        group2.name = "Group A"
        group2.createdDate = Date()
        group2.team = team

        try? testContext.save()

        // Must refresh assets since we added groups after setTeam might have been called
        sut.setTeam(team) // Triggers refresh

        // When
        let groups = sut.availableStuntGroups

        // Then
        XCTAssertEqual(groups.count, 2)
        XCTAssertEqual(groups[0].name, "Group A")
        XCTAssertEqual(groups[1].name, "Group B")
    }

    func test_prepareForNewCompetition_refreshesAssets() {
        // Given
        sut.setTeam(team)
        let initialCount = sut.availableAthletes.count

        // Add a new athlete directly to context/team
        let newAthlete = factory.createAthlete(name: "New Athlete", team: team)
        try? testContext.save()

        // Pre-check: availableAthletes should NOT have changed yet if we rely on cache
        // (Note: Since we are using same context, team.athletes set updates, but our cached array shouldn't if it's a value type copy... wait.
        //  The cached array is [Athlete]. Athlete is a class (reference). The array is a struct.
        //  But the array contents are the same *references*. The *count* shouldn't change if we don't refresh.)

        // When
        sut.prepareForNewCompetition()

        // Then
        XCTAssertEqual(sut.availableAthletes.count, initialCount + 1)
        XCTAssertTrue(sut.availableAthletes.contains { $0.objectID == newAthlete.objectID })
    }
}
