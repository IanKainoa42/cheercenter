import CoreData
import XCTest

@testable import CheerCenter

@MainActor
final class RunThruSynchronizationTests: XCTestCase {

    private var testContext: NSManagedObjectContext!
    private var sut: PracticeTrackerViewModel!
    private var team: Team!
    private var routine: Routine!
    private var tumbleSkill: Skill!
    private var stuntSkill: Skill!
    private var otherSkill: Skill!

    override func setUp() {
        super.setUp()
        testContext = SharedTestCoreDataStack.shared.managedObjectContext
        sut = PracticeTrackerViewModel(coreDataService: BaseCoreDataService(context: testContext))

        // Create initial data
        team = Team(context: testContext)
        team.name = "Test Team"
        team.id = UUID()
        team.createdDate = Date()

        routine = Routine(context: testContext)
        routine.team = team

        // Create skills with different types
        tumbleSkill = Skill(context: testContext)
        tumbleSkill.name = "Back Tuck"
        tumbleSkill.sectionName = "Tumbling"
        tumbleSkill.id = UUID()
        tumbleSkill.routine = routine

        stuntSkill = Skill(context: testContext)
        stuntSkill.name = "Lib"
        stuntSkill.sectionName = "Stunts"
        stuntSkill.id = UUID()
        stuntSkill.routine = routine

        otherSkill = Skill(context: testContext)
        otherSkill.name = "Dance"
        otherSkill.sectionName = "Dance"
        otherSkill.id = UUID()
        otherSkill.routine = routine

        try? testContext.save()

        // Initialize VM with team
        sut.setTeam(team)
    }

    override func tearDown() {
        try? SharedTestCoreDataStack.shared.clearAllData()
        testContext = nil
        sut = nil
        team = nil
        routine = nil
        super.tearDown()
    }

    // MARK: - Type -> Skills Sync Tests

    func test_changeTypeToFullOut_selectsAllSkills() async {
        // Given: Only one skill is selected initially
        sut.selectedSkills = [tumbleSkill]

        // When: Change type to Full Out
        sut.runThruType = .fullOut

        // Wait for Combine pipeline
        try? await Task.sleep(nanoseconds: 100_000_000)

        // Then: All skills should be selected
        XCTAssertEqual(sut.selectedSkills.count, 3)
        XCTAssertTrue(sut.selectedSkills.contains(tumbleSkill))
        XCTAssertTrue(sut.selectedSkills.contains(stuntSkill))
        XCTAssertTrue(sut.selectedSkills.contains(otherSkill))
    }

    func test_changeTypeToTumblingOnly_selectsOnlyTumbleSkills() async {
        // Given: Full out is selected
        sut.selectedSkills = Set(sut.allRoutineSkills)

        // When: Change type to Tumbling Only
        sut.runThruType = .tumblingOnly

        // Wait for Combine
        try? await Task.sleep(nanoseconds: 100_000_000)

        // Then: Only tumble skills should be selected
        XCTAssertEqual(sut.selectedSkills.count, 1)
        XCTAssertTrue(sut.selectedSkills.contains(tumbleSkill))
        XCTAssertFalse(sut.selectedSkills.contains(stuntSkill))
    }

    func test_changeTypeToStuntsOnly_selectsOnlyStuntSkills() async {
        // Given: Full out is selected
        sut.selectedSkills = Set(sut.allRoutineSkills)

        // When: Change type to Stunts Only
        sut.runThruType = .stuntsOnly

        // Wait for Combine
        try? await Task.sleep(nanoseconds: 100_000_000)

        // Then: Only stunt skills should be selected
        XCTAssertEqual(sut.selectedSkills.count, 1)
        XCTAssertTrue(sut.selectedSkills.contains(stuntSkill))
        XCTAssertFalse(sut.selectedSkills.contains(tumbleSkill))
    }

    // MARK: - Skills -> Type Sync Tests

    func test_selectAllSkills_changesTypeToFullOut() async {
        // Given: Tumbling Only is selected
        sut.runThruType = .tumblingOnly
        sut.selectedSkills = [tumbleSkill]

        // When: Manually select all skills
        sut.selectedSkills = [tumbleSkill, stuntSkill, otherSkill]

        // Wait for Combine
        try? await Task.sleep(nanoseconds: 100_000_000)

        // Then: Type should switch to Full Out
        XCTAssertEqual(sut.runThruType, .fullOut)
    }

    func test_selectOnlyTumbleSkills_changesTypeToTumblingOnly() async {
        // Given: Full Out is selected
        sut.runThruType = .fullOut

        // When: Manually select only tumble skills
        sut.selectedSkills = [tumbleSkill]

        // Wait for Combine
        try? await Task.sleep(nanoseconds: 100_000_000)

        // Then: Type should switch to Tumbling Only
        XCTAssertEqual(sut.runThruType, .tumblingOnly)
    }

    func test_selectMixedSkills_changesTypeToSectionsSelect() async {
        // Given: Full Out is selected
        sut.runThruType = .fullOut

        // When: Manually select a mix that doesn't match a preset (e.g. Tumble + Dance)
        // Note: Logic assumes "Sections Select" if no exact match
        sut.selectedSkills = [tumbleSkill, otherSkill]

        // Wait for Combine
        try? await Task.sleep(nanoseconds: 100_000_000)

        // Then: Type should switch to Sections Select
        XCTAssertEqual(sut.runThruType, .sectionsSelect)
    }

    // MARK: - Integration

    func test_prepareForNewSession_initializesToFullOutAndAllSkills() {
        // When
        sut.prepareForNewSession()

        // Then
        XCTAssertEqual(sut.runThruType, .fullOut)
        XCTAssertEqual(sut.selectedSkills.count, 3)
    }
}
