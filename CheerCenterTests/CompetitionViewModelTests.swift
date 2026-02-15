import CoreData
import XCTest

@testable import CheerCenter

@MainActor
final class CompetitionViewModelTests: XCTestCase {
    var testContext: NSManagedObjectContext!
    var coreDataService: BaseCoreDataService!
    var sut: CompetitionViewModel!
    var team: Team!

    override func setUp() {
        super.setUp()
        testContext = SharedTestCoreDataStack.shared.managedObjectContext
        try? SharedTestCoreDataStack.shared.clearAllData()
        coreDataService = BaseCoreDataService(context: testContext)
        sut = CompetitionViewModel(coreDataService: coreDataService)

        // Create Team
        team = Team(context: testContext)
        team.id = UUID()
        team.name = "Test Team"
        team.createdDate = Date()
        team.level = 1
        sut.setTeam(team)
    }

    override func tearDown() {
        try? SharedTestCoreDataStack.shared.clearAllData()
        testContext?.reset()
        sut = nil
        team = nil
        coreDataService = nil
        testContext = nil
        super.tearDown()
    }

    func test_availableAthletes_returnsSortedAthletes() throws {
        // Given
        let athlete1 = Athlete(context: testContext)
        athlete1.id = UUID()
        athlete1.name = "Zoe Adams"
        athlete1.firstName = "Zoe"
        athlete1.lastName = "Adams"
        athlete1.team = team

        let athlete2 = Athlete(context: testContext)
        athlete2.id = UUID()
        athlete2.name = "Amy Baker"
        athlete2.firstName = "Amy"
        athlete2.lastName = "Baker"
        athlete2.team = team

        // Save so objects get permanent IDs (required by CoreDataSafetyUtils.isValidObject)
        try testContext.save()

        // Invalidate cache after adding athletes
        sut.resetForm()

        // When
        let result = sut.availableAthletes

        // Then
        XCTAssertEqual(result.count, 2)
        XCTAssertEqual(result.first?.firstName, "Amy") // Amy Baker < Zoe Adams
        XCTAssertEqual(result.last?.firstName, "Zoe")
    }

    func test_availableStuntGroups_returnsSortedGroups() {
        // Given
        let group1 = StuntGroup(context: testContext)
        group1.id = UUID()
        group1.name = "Z Group"
        group1.createdDate = Date()
        group1.team = team

        let group2 = StuntGroup(context: testContext)
        group2.id = UUID()
        group2.name = "A Group"
        group2.createdDate = Date()
        group2.team = team

        // When
        let result = sut.availableStuntGroups

        // Then
        XCTAssertEqual(result.count, 2)
        XCTAssertEqual(result.first?.name, "A Group")
        XCTAssertEqual(result.last?.name, "Z Group")
    }

    func test_availableSkills_returnsSortedSkills() {
        // Given
        let routine = Routine(context: testContext)
        routine.id = UUID()
        routine.team = team

        let skill1 = Skill(context: testContext)
        skill1.id = UUID()
        skill1.name = "Skill B"
        skill1.sectionOrder = 1
        skill1.routine = routine

        let skill2 = Skill(context: testContext)
        skill2.id = UUID()
        skill2.name = "Skill A"
        skill2.sectionOrder = 1
        skill2.routine = routine

        let skill3 = Skill(context: testContext)
        skill3.id = UUID()
        skill3.name = "Skill C"
        skill3.sectionOrder = 2
        skill3.routine = routine

        // When
        let result = sut.availableSkills

        // Then
        XCTAssertEqual(result.count, 3)
        // Sorts by sectionOrder then name
        XCTAssertEqual(result[0].name, "Skill A")
        XCTAssertEqual(result[1].name, "Skill B")
        XCTAssertEqual(result[2].name, "Skill C")
    }

    func test_availableAthletes_updatesAfterResetForm() {
        // Given
        let athlete1 = Athlete(context: testContext)
        athlete1.id = UUID()
        athlete1.firstName = "Amy"
        athlete1.lastName = "Baker"
        athlete1.team = team

        _ = sut.availableAthletes // Prime cache if any

        // Add new athlete
        let athlete2 = Athlete(context: testContext)
        athlete2.id = UUID()
        athlete2.firstName = "Zoe"
        athlete2.lastName = "Adams"
        athlete2.team = team

        // When
        sut.resetForm() // Should invalidate cache
        let result = sut.availableAthletes

        // Then
        XCTAssertEqual(result.count, 2)
    }
}
