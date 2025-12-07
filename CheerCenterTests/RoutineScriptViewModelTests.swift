//
//  RoutineScriptViewModelTests.swift
//  CheerCenterTests
//
//  Created by Ian Richardson on 11/10/25.
//

import CoreData
import XCTest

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
        viewModel = RoutineScriptViewModel(
            team: testTeam, coreDataService: BaseCoreDataService(context: testContext))
    }

    override func tearDown() {
        try? testStack.clearAllData()
        testContext = nil
        testStack = nil
        viewModel = nil
        testTeam = nil
        super.tearDown()
    }

    /*
    // MARK: - Test `createNewSkill` - OBSOLETE (Refactored to RoutineScriptSyncService)
    
    func test_createNewSkill_createsAndConfiguresSkillCorrectly() async {
        // ... Logic moved to SyncService
    }
    
    // MARK: - Test `assignAthletes` - OBSOLETE
    
    func test_assignAthletes_assignsCorrectNumberOfAthletes() throws {
         // ... Logic moved to SyncService
    }
    
    func test_assignAthletes_handlesEmptyAthleteListGracefully() {
         // ... Logic moved to SyncService
    }
    
    // MARK: - Test `createAndAssignStuntGroup` - OBSOLETE
    
    func test_createAndAssignStuntGroup_createsGroupAndAssignsAthletes() throws {
         // ... Logic moved to SyncService
    }
    
    func test_createAndAssignStuntGroup_handlesEmptyAthleteList() {
         // ... Logic moved to SyncService
    }
    */
}

// MARK: - Test Helpers

/*
extension RoutineScriptViewModelTests {
    /// Creates a test work item tuple for helper function inputs.
    private func createTestWorkItem(skillName: String, groupCount: Int = 1, categoryName: String)
        -> (
            categoryPlan: RoutineDifficultyCategoryPlan, skillGroup: SkillGroupEntry,
            categoryName: String
        )
    {
        let categoryPlan = RoutineDifficultyCategoryPlan(
            type: .stunts, overview: "", skillSlots: [], participationDriver: nil, notes: "",
            skillGroups: [])
        let skillGroup = SkillGroupEntry(skillName: skillName, groupCount: groupCount)
        return (categoryPlan, skillGroup, categoryName)
    }
}
*/

extension SharedTestCoreDataStack {
    func createTestCategory(name: String, in context: NSManagedObjectContext) -> NSManagedObject {
        let category = NSEntityDescription.insertNewObject(forEntityName: "Category", into: context)
        category.setValue(name, forKey: "name")
        return category
    }

    func createTestSection(
        name: String, order: Int16, routine: Routine, in context: NSManagedObjectContext
    ) -> Section {
        let section = Section(context: context)
        section.id = UUID()
        section.name = name
        section.order = order
        section.routine = routine
        return section
    }
}
