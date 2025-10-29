import XCTest
import CoreData
@testable import CheerCenter

/// A mock NSFetchedResultsController that can be configured to throw an error.
class MockErrorFRC<T: NSFetchRequestResult>: NSFetchedResultsController<T> {
    var shouldThrowError = false
    var mockError = NSError(domain: "MockFRCError", code: 123, userInfo: [NSLocalizedDescriptionKey: "Simulated fetch error."])

    override func performFetch() throws {
        if shouldThrowError {
            throw mockError
        }
        try super.performFetch()
    }
}

/// A mock implementation of `SkillViewModelProtocol` for testing purposes.
class MockSkillViewModel: SkillViewModelProtocol {
    // MARK: - Test Configuration
    var stuntSkillNames: Set<String> = []
    var tossSkillNames: Set<String> = []
    var context: NSManagedObjectContext

    // MARK: - Call Recording
    var assignGroupCallCount = 0
    var unassignGroupCallCount = 0
    var lastAssignedGroup: (group: StuntGroup, skill: Skill)?
    var lastUnassignedGroup: (group: StuntGroup, skill: Skill)?

    init(context: NSManagedObjectContext) {
        self.context = context
    }

    // MARK: - Protocol Conformance
    func isStuntOrTossSkill(_ skill: Skill) -> Bool {
        let skillName = skill.name ?? ""
        return stuntSkillNames.contains(skillName) || tossSkillNames.contains(skillName)
    }

    func isTossSkill(_ skillName: String) -> Bool {
        return tossSkillNames.contains(skillName)
    }

    func assignStuntGroup(_ group: StuntGroup, to skill: Skill, context: NSManagedObjectContext) {
        assignGroupCallCount += 1
        lastAssignedGroup = (group, skill)
        // Simulate the assignment for `isGroup` checks
        skill.addToStuntGroups(group)
    }

    func unassignStuntGroup(_ group: StuntGroup, from skill: Skill, context: NSManagedObjectContext) {
        unassignGroupCallCount += 1
        lastUnassignedGroup = (group, skill)
        // Simulate the unassignment for `isGroup` checks
        skill.removeFromStuntGroups(group)
    }
}

@MainActor
final class StuntsTabViewModelTests: XCTestCase {

    var coreDataStack: TestCoreDataStack!
    var context: NSManagedObjectContext!
    var mockSkillViewModel: MockSkillViewModel!
    var stuntGroupViewModel: StuntGroupViewModel!
    var team: Team!
    var routine: Routine!
    var viewModel: StuntsTabViewModel!

    override func setUpWithError() throws {
        try super.setUpWithError()
        coreDataStack = TestCoreDataStack()
        context = coreDataStack.context

        team = Team(context: viewContext)
        team.name = "Test Team"
        
        routine = Routine(context: viewContext)
        team.routine = routine

        // Use the mock SkillViewModel
        mockSkillViewModel = MockSkillViewModel(context: context)
        stuntGroupViewModel = StuntGroupViewModel(coreDataService: BaseCoreDataService(context: context))
    }

    override func tearDownWithError() throws {
        coreDataStack = nil
        context = nil
        mockSkillViewModel = nil
        stuntGroupViewModel = nil
        team = nil
        routine = nil
        viewModel = nil
        try super.tearDownWithError()
    }

    private func createSkill(name: String, sectionName: String, sectionOrder: Int16) {
        let skill = Skill(context: viewContext)
        skill.name = name
        skill.sectionName = sectionName
        skill.sectionOrder = sectionOrder
        skill.routine = routine
    }

    private func initializeViewModelAndFetch() {
        viewModel = StuntsTabViewModel(
            team: team,
            routine: routine,
            viewContext: context,
            skillViewModel: mockSkillViewModel, // Inject the mock
            stuntGroupViewModel: stuntGroupViewModel
        )
        viewModel.fetchData()
    }

    // MARK: - Test Cases

    func test_processFetchedSkills_usesMockToCategorizeSkills() {
        // ARRANGE: Configure the mock
        mockSkillViewModel.stuntSkillNames = ["Switch Up", "Full Up"]
        mockSkillViewModel.tossSkillNames = ["Basket Toss"]

        // Create skills that will be processed
        createSkill(name: "Switch Up", sectionName: "Stunts", sectionOrder: 1)
        createSkill(name: "Full Up", sectionName: "Stunts", sectionOrder: 1)
        createSkill(name: "Basket Toss", sectionName: "Tosses", sectionOrder: 2)
        createSkill(name: "Back Handspring", sectionName: "Tumbling", sectionOrder: 3) // This one will be ignored by the mock

        // ACT
        initializeViewModelAndFetch()

        // ASSERT
        XCTAssertEqual(viewModel.stuntSkills.count, 2, "There should be 2 stunt skills as defined by the mock.")
        XCTAssertEqual(viewModel.tossSkills.count, 1, "There should be 1 toss skill as defined by the mock.")
        XCTAssertEqual(viewModel.sections.count, 2, "There should be 2 sections containing stunt/toss skills.")
    }

    func test_toggleGroupAssignment_togglesAssignmentState() {
        // ARRANGE
        mockSkillViewModel.stuntSkillNames = ["Switch Up"]
        createSkill(name: "Switch Up", sectionName: "Stunts", sectionOrder: 1)
        let group = StuntGroup(context: context)
        group.name = "Test Group"
        group.team = team
        try! context.save()

        initializeViewModelAndFetch()

        guard let skill = viewModel.stuntSkills.first else {
            XCTFail("Stunt skill should exist for test setup.")
            return
        }

        XCTAssertFalse(viewModel.isGroup(group, assignedTo: skill), "Group should start unassigned.")

        // ACT: Toggle ON
        viewModel.toggleGroupAssignment(for: group, skill: skill)

        // ASSERT: Check that the mock's 'assign' method was called
        XCTAssertTrue(viewModel.isGroup(group, assignedTo: skill), "Group should be assigned after toggling on.")
        XCTAssertEqual(mockSkillViewModel.assignGroupCallCount, 1, "assignStuntGroup should have been called once.")
        XCTAssertEqual(mockSkillViewModel.unassignGroupCallCount, 0, "unassignStuntGroup should not have been called.")
        XCTAssertEqual(mockSkillViewModel.lastAssignedGroup?.group, group)
        XCTAssertEqual(mockSkillViewModel.lastAssignedGroup?.skill, skill)

        // ACT: Toggle OFF
        viewModel.toggleGroupAssignment(for: group, skill: skill)

        // ASSERT: Check that the mock's 'unassign' method was called
        XCTAssertFalse(viewModel.isGroup(group, assignedTo: skill), "Group should be unassigned after toggling off.")
        XCTAssertEqual(mockSkillViewModel.assignGroupCallCount, 1, "assignStuntGroup call count should remain 1.")
        XCTAssertEqual(mockSkillViewModel.unassignGroupCallCount, 1, "unassignStuntGroup should have been called once.")
        XCTAssertEqual(mockSkillViewModel.lastUnassignedGroup?.group, group)
        XCTAssertEqual(mockSkillViewModel.lastUnassignedGroup?.skill, skill)
    }

    func test_fetchData_whenFRCThrowsError_handlesGracefully() {
        // ARRANGE: Create mock FRCs that will throw errors
        let mockStuntGroupsFRC = MockErrorFRC<StuntGroup>(
            fetchRequest: StuntGroup.fetchRequest(),
            managedObjectContext: context,
            sectionNameKeyPath: nil,
            cacheName: nil
        )
        mockStuntGroupsFRC.shouldThrowError = true

        // Initialize the ViewModel
        viewModel = StuntsTabViewModel(
            team: team,
            routine: routine,
            viewContext: context,
            skillViewModel: mockSkillViewModel,
            stuntGroupViewModel: stuntGroupViewModel
        )

        // Replace the real FRC with our mock
        viewModel.stuntGroupsFRC = mockStuntGroupsFRC

        // ACT: Call fetchData, which should now trigger the catch block
        viewModel.fetchData()

        // ASSERT: The app should not crash, and the data arrays should be empty.
        XCTAssertTrue(viewModel.stuntGroups.isEmpty, "Stunt groups should be empty after a fetch error.")
        XCTAssertTrue(viewModel.stuntSkills.isEmpty, "Stunt skills should be empty as the fetch process was interrupted.")
        XCTAssertTrue(viewModel.sections.isEmpty, "Sections should be empty after a fetch error.")
        XCTAssertNotNil(viewModel.errorMessage, "errorMessage should be set after a fetch error.")
        XCTAssertTrue(viewModel.errorMessage?.contains("Simulated fetch error") ?? false, "Error message should contain the underlying error description.")
    }
}

/// A helper class to create an in-memory Core Data stack for testing purposes.
final class TestCoreDataStack {
    let container: NSPersistentContainer
    let context: NSManagedObjectContext

    init() {
        container = NSPersistentContainer(name: "CheerCenter", managedObjectModel: Self.model)
        let description = NSPersistentStoreDescription()
        description.type = NSInMemoryStoreType // Use in-memory store

        container.persistentStoreDescriptions = [description]
        container.loadPersistentStores { _, error in
            if let error = error {
                fatalError("Failed to load in-memory store: \(error)")
            }
        }
        context = container.newBackgroundContext()
    }

    static let model: NSManagedObjectModel = {
        // Assumes your model file is named "CheerCenter.xcdatamodeld"
        let modelURL = Bundle(for: StuntsTabViewModelTests.self).url(forResource: "CheerCenter", withExtension: "momd")!
        return NSManagedObjectModel(contentsOf: modelURL)!
    }()
}
