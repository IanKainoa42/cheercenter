import XCTest
import CoreData
import Combine
@testable import CheerCenter

@MainActor
final class StuntsTabViewModelTests: XCTestCase {

    var viewContext: NSManagedObjectContext!
    var coreDataService: BaseCoreDataService!
    var skillViewModel: SkillViewModel!
    var stuntGroupViewModel: StuntGroupViewModel!
    var team: Team!
    var routine: Routine!
    var sut: StuntsTabViewModel!
    private var cancellables: Set<AnyCancellable> = []

    override func setUpWithError() throws {
        try super.setUpWithError()
        // Use an in-memory store for testing to ensure test isolation.
        viewContext = PersistenceController(inMemory: true).container.viewContext
        coreDataService = BaseCoreDataService(context: viewContext)
        skillViewModel = SkillViewModel(coreDataService: coreDataService)
        stuntGroupViewModel = StuntGroupViewModel(coreDataService: coreDataService)

        // --- GIVEN ---
        // Create mock data for the tests.
        team = Team(context: viewContext)
        team.name = "Test Team"

        routine = Routine(context: viewContext)
        routine.name = "Test Routine"
        team.routine = routine

        // Create some stunt groups
        let group1 = StuntGroup(context: viewContext)
        group1.name = "Group A"
        group1.team = team

        let group2 = StuntGroup(context: viewContext)
        group2.name = "Group B"
        group2.team = team

        // Create a mix of skills
        createSkill(name: "Full Up", category: "Stunts", routine: routine)
        createSkill(name: "Rewind", category: "Stunts", routine: routine)
        createSkill(name: "Basket Toss", category: "Tosses", routine: routine)
        createSkill(name: "Back Handspring", category: "Standing Tumbling", routine: routine)

        try viewContext.save()
    }

    override func tearDownWithError() throws {
        viewContext = nil
        coreDataService = nil
        skillViewModel = nil
        stuntGroupViewModel = nil
        team = nil
        routine = nil
        sut = nil
        cancellables.removeAll()
        try super.tearDownWithError()
    }

    // Helper to create skills
    private func createSkill(name: String, category: String, routine: Routine) {
        let skill = Skill(context: viewContext)
        skill.name = name
        skill.routine = routine
        
        // Mock category logic for testing purposes
        // In a real scenario, you might use a mock CategoryService
        if category == "Stunts" {
            skill.sectionName = "Stunts"
        } else if category == "Tosses" {
            skill.sectionName = "Tosses"
        }
    }

    // MARK: - Test Cases

    func test_init_withRoutine_correctlyFiltersSkillsAndFetchesGroups() {
        // --- WHEN ---
        // Initialize the System Under Test (SUT)
        sut = StuntsTabViewModel(
            team: team,
            routine: routine,
            viewContext: viewContext,
            skillViewModel: skillViewModel,
            stuntGroupViewModel: stuntGroupViewModel
        )

        // --- THEN ---
        // Verify the published arrays are populated correctly.
        XCTAssertEqual(sut.stuntGroups.count, 2, "Should fetch all stunt groups for the team.")
        XCTAssertEqual(sut.stuntSkills.count, 2, "Should filter and find 2 stunt skills.")
        XCTAssertEqual(
            Set(sut.stuntSkills.compactMap { $0.name }),
            Set(["Full Up", "Rewind"]),
            "Stunt skills should include expected stunt-focused skills."
        )
        XCTAssertEqual(sut.tossSkills.count, 1, "Should filter and find 1 toss skill.")
        XCTAssertEqual(
            Set(sut.tossSkills.compactMap { $0.name }),
            Set(["Basket Toss"]),
            "Toss skills should include expected toss-focused skills."
        )
    }

    func test_init_withoutRoutine_hasEmptySkillArrays() {
        // --- GIVEN ---
        // A team without a routine
        let teamWithoutRoutine = Team(context: viewContext)
        teamWithoutRoutine.name = "No Routine Team"

        // --- WHEN ---
        sut = StuntsTabViewModel(
            team: teamWithoutRoutine,
            routine: nil, // Explicitly pass nil for the routine
            viewContext: viewContext,
            skillViewModel: skillViewModel,
            stuntGroupViewModel: stuntGroupViewModel
        )

        // --- THEN ---
        XCTAssertTrue(sut.stuntSkills.isEmpty, "Stunt skills should be empty when there is no routine.")
        XCTAssertTrue(sut.tossSkills.isEmpty, "Toss skills should be empty when there is no routine.")
        XCTAssertTrue(sut.stuntGroups.isEmpty, "Stunt groups should be empty if they are not associated with the team.")
    }

    func test_controllerDidChangeContent_whenNewSkillAdded_updatesPublishedArrays() {
        // --- GIVEN ---
        // Initialize the ViewModel first
        sut = StuntsTabViewModel(
            team: team,
            routine: routine,
            viewContext: viewContext,
            skillViewModel: skillViewModel,
            stuntGroupViewModel: stuntGroupViewModel
        )

        // Expectation for the async change to be published
        let expectation = XCTestExpectation(description: "ViewModel should update its tossSkills array.")

        // Subscribe to the publisher to know when it changes
        sut.$tossSkills
            .dropFirst() // Ignore the initial value
            .sink { newTossSkills in
                if newTossSkills.count == 2 {
                    expectation.fulfill()
                }
            }
            .store(in: &cancellables)

        // --- WHEN ---
        // Add a new toss skill to the context and save.
        // This will trigger the NSFetchedResultsController delegate method.
        createSkill(name: "Second Basket Toss", category: "Tosses", routine: routine)
        try! viewContext.save()

        // --- THEN ---
        // Wait for the expectation to be fulfilled.
        wait(for: [expectation], timeout: 1.0)

        XCTAssertEqual(sut.tossSkills.count, 2, "The tossSkills array should now contain 2 skills.")
        XCTAssertEqual(sut.stuntSkills.count, 2, "The stuntSkills count should remain unchanged.")
    }

    func test_toggleGroupAssignment_togglesAssignmentState() {
        // --- GIVEN ---
        sut = StuntsTabViewModel(
            team: team,
            routine: routine,
            viewContext: viewContext,
            skillViewModel: skillViewModel,
            stuntGroupViewModel: stuntGroupViewModel
        )

        guard let group = sut.stuntGroups.first else {
            XCTFail("Stunt group should exist for test setup.")
            return
        }

        guard let skill = sut.stuntSkills.first else {
            XCTFail("Stunt skill should exist for test setup.")
            return
        }

        XCTAssertFalse(sut.isGroup(group, assignedTo: skill), "Group should start unassigned.")

        // --- WHEN & THEN ---
        let assignExpectation = expectation(description: "Assignment notification received")
        let assignObserver = NotificationCenter.default.addObserver(
            forName: .skillAssignmentChanged,
            object: nil,
            queue: .main
        ) { _ in
            assignExpectation.fulfill()
        }

        sut.toggleGroupAssignment(for: group, skill: skill)
        wait(for: [assignExpectation], timeout: 1.0)
        NotificationCenter.default.removeObserver(assignObserver)

        viewContext.performAndWait {
            viewContext.refresh(skill, mergeChanges: true)
        }
        XCTAssertTrue(sut.isGroup(group, assignedTo: skill), "Group should be assigned after toggling on.")

        let unassignExpectation = expectation(description: "Unassignment notification received")
        let unassignObserver = NotificationCenter.default.addObserver(
            forName: .skillAssignmentChanged,
            object: nil,
            queue: .main
        ) { _ in
            unassignExpectation.fulfill()
        }

        sut.toggleGroupAssignment(for: group, skill: skill)
        wait(for: [unassignExpectation], timeout: 1.0)
        NotificationCenter.default.removeObserver(unassignObserver)

        viewContext.performAndWait {
            viewContext.refresh(skill, mergeChanges: true)
        }
        XCTAssertFalse(sut.isGroup(group, assignedTo: skill), "Group should be unassigned after toggling off.")
    }
}
