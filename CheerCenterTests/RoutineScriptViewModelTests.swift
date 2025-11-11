//
//  RoutineScriptViewModelTests.swift
//  CheerCenterTests
//
//  Created by Ian Richardson on 11/10/25.
//

import XCTest
import CoreData
@testable import CheerCenter

@MainActor
final class RoutineScriptViewModelTests: XCTestCase {

    var testContext: NSManagedObjectContext!
    var testStack: SharedTestCoreDataStack!
    var viewModel: RoutineScriptViewModel!
    var testTeam: Team!

    override func setUp() {
        super.setUp()
        testStack = SharedTestCoreDataStack.shared
        testContext = testStack.managedObjectContext
        try? testStack.clearAllData()

        // Create a test team required by the ViewModel
        testTeam = testStack.createTestTeam(name: "Test Team", level: 5)
        viewModel = RoutineScriptViewModel(team: testTeam, coreDataService: BaseCoreDataService(context: testContext))
    }

    override func tearDown() {
        try? testStack.clearAllData()
        testContext = nil
        testStack = nil
        viewModel = nil
        testTeam = nil
        super.tearDown()
    }

    // MARK: - Test `createNewSkill`

    func test_createNewSkill_createsAndConfiguresSkillCorrectly() async {
        // Given
        let routine = await viewModel.ensureRoutineExists(for: testTeam, in: testContext)
        let category = testStack.createTestCategory(name: "Stunts", in: testContext)
        let section = testStack.createTestSection(name: "Opening", order: 1, routine: routine, in: testContext)
        
        let workItem = createTestWorkItem(skillName: "Double Up", categoryName: "Stunts")
        let sectionMap = [section.name!: section]
        let sections = [RoutineScriptSection(title: "Opening", counts: [:])]

        // When
        let newSkill = viewModel.createNewSkill(
            for: workItem,
            routine: routine,
            category: category,
            sectionMap: sectionMap,
            sections: sections,
            in: testContext
        )

        // Then
        XCTAssertEqual(newSkill.name, "Double Up")
        XCTAssertEqual(newSkill.difficulty, "Level 5")
        XCTAssertEqual(newSkill.routine, routine)
        XCTAssertEqual(newSkill.category, category)
        XCTAssertEqual(newSkill.section, section)
        XCTAssertEqual(newSkill.sectionOrder, 1)
    }

    // MARK: - Test `assignAthletes`

    func test_assignAthletes_assignsCorrectNumberOfAthletes() throws {
        // Given
        let skill = Skill(context: testContext)
        let athletes = (1...5).map { testStack.createTestAthlete(name: "Athlete \($0)", team: testTeam).objectID }
        var athleteIndex = 0
        let groupCount = 2 // We expect athletes to be split between 2 skills
        
        // When
        viewModel.assignAthletes(to: skill, groupCount: groupCount, athletes: athletes, athleteIndex: &athleteIndex, in: testContext)

        // Then
        let expectedCount = max(1, athletes.count / max(1, groupCount)) // 5 / 2 = 2
        XCTAssertEqual(skill.athletes?.count, expectedCount)
        XCTAssertEqual(athleteIndex, expectedCount)
        
        let assignedAthlete = (skill.athletes as? Set<Athlete>)?.first
        let assignedAthleteID = try XCTUnwrap(assignedAthlete?.objectID)
        XCTAssertTrue(athletes.contains(assignedAthleteID))
    }
    
    func test_assignAthletes_handlesEmptyAthleteListGracefully() {
        // Given
        let skill = Skill(context: testContext)
        let athletes: [NSManagedObjectID] = []
        var athleteIndex = 0
        
        // When
        viewModel.assignAthletes(to: skill, groupCount: 1, athletes: athletes, athleteIndex: &athleteIndex, in: testContext)
        
        // Then
        XCTAssertEqual(skill.athletes?.count, 0)
        XCTAssertEqual(athleteIndex, 0)
    }

    // MARK: - Test `createAndAssignStuntGroup`

    func test_createAndAssignStuntGroup_createsGroupAndAssignsAthletes() throws {
        // Given
        let skill = Skill(context: testContext)
        let athletes = (1...5).map { testStack.createTestAthlete(name: "Athlete \($0)", team: testTeam) }
        let athleteIDs = athletes.map { $0.objectID }
        var stuntGroupIndex = 0

        // When
        viewModel.createAndAssignStuntGroup(
            for: skill,
            skillName: "Rewind",
            team: testTeam,
            athletes: athleteIDs,
            stuntGroupIndex: &stuntGroupIndex,
            in: testContext
        )

        // Then
        XCTAssertEqual(skill.stuntGroups?.count, 1)
        XCTAssertEqual(stuntGroupIndex, 1)

        guard let stuntGroup = (skill.stuntGroups as? Set<StuntGroup>)?.first else {
            XCTFail("Stunt group should have been created and assigned.")
            return
        }

        XCTAssertEqual(stuntGroup.name, "Rewind Group 1")
        XCTAssertEqual(stuntGroup.team, testTeam)
        XCTAssertNotNil(stuntGroup.flyer)
        XCTAssertNotNil(stuntGroup.mainBase)
        XCTAssertNotNil(stuntGroup.sideBase)
        XCTAssertNotNil(stuntGroup.spotter)
        XCTAssertNotNil(stuntGroup.frontSpot)
        
        // Verify an athlete was assigned
        let flyer = try XCTUnwrap(stuntGroup.flyer)
        XCTAssertTrue(athletes.contains(flyer))
    }
    
    func test_createAndAssignStuntGroup_handlesEmptyAthleteList() {
        // Given
        let skill = Skill(context: testContext)
        let athletes: [NSManagedObjectID] = []
        var stuntGroupIndex = 0
        
        // When
        viewModel.createAndAssignStuntGroup(
            for: skill,
            skillName: "Hitch",
            team: testTeam,
            athletes: athletes,
            stuntGroupIndex: &stuntGroupIndex,
            in: testContext
        )
        
        // Then
        XCTAssertEqual(skill.stuntGroups?.count, 1)
        XCTAssertEqual(stuntGroupIndex, 1)
        
        guard let stuntGroup = (skill.stuntGroups as? Set<StuntGroup>)?.first else {
            XCTFail("Stunt group should have been created.")
            return
        }
        
        // Positions should be nil since there were no athletes to assign
        XCTAssertNil(stuntGroup.flyer)
        XCTAssertNil(stuntGroup.mainBase)
    }
}

// MARK: - Test Helpers

extension RoutineScriptViewModelTests {
    /// Creates a test work item tuple for helper function inputs.
    private func createTestWorkItem(skillName: String, groupCount: Int = 1, categoryName: String) -> (categoryPlan: RoutineDifficultyCategoryPlan, skillGroup: SkillGroupEntry, categoryName: String) {
        let categoryPlan = RoutineDifficultyCategoryPlan(type: .stunts, overview: "", skillSlots: [], participationDriver: nil, notes: "", skillGroups: [])
        let skillGroup = SkillGroupEntry(skillName: skillName, groupCount: groupCount)
        return (categoryPlan, skillGroup, categoryName)
    }
}

extension SharedTestCoreDataStack {
    func createTestCategory(name: String, in context: NSManagedObjectContext) -> NSManagedObject {
        let category = NSEntityDescription.insertNewObject(forEntityName: "Category", into: context)
        category.setValue(name, forKey: "name")
        return category
    }
    
    func createTestSection(name: String, order: Int16, routine: Routine, in context: NSManagedObjectContext) -> Section {
        let section = Section(context: context)
        section.id = UUID()
        section.name = name
        section.order = order
        section.routine = routine
        return section
    }
}