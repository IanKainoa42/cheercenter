//
//  RoutineScriptPersistenceTests.swift
//  CheerCenterTests
//
//  Created by Ian Richardson on 1/27/25.
//

import CoreData
import XCTest

@testable import CheerCenter

/// Comprehensive persistence tests for the Routine Script feature
/// Tests verify data persistence, team isolation, and edge case handling
@MainActor
final class RoutineScriptPersistenceTests: XCTestCase {
    var testContext: NSManagedObjectContext!
    var testStore: RoutineScriptStore!
    var team1: Team!
    var team2: Team!

    override func setUp() {
        super.setUp()
        testContext = SharedTestCoreDataStack.shared.managedObjectContext
        try? SharedTestCoreDataStack.shared.clearAllData()

        // Use a test UserDefaults suite to avoid polluting standard UserDefaults
        // Use a consistent suite name per test class to test persistence properly
        let suiteName = "com.cheercenter.routinescript.test"
        guard let testDefaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create test UserDefaults suite")
            return
        }
        testStore = RoutineScriptStore(userDefaults: testDefaults)

        // Clear any existing test data before each test
        clearTestUserDefaults(testDefaults)

        // Create test teams
        team1 = createTestTeam(name: "Team 1")
        team2 = createTestTeam(name: "Team 2")
    }

    override func tearDown() {
        // Clean up test UserDefaults after each test to ensure test isolation
        let suiteName = "com.cheercenter.routinescript.test"
        if let testDefaults = UserDefaults(suiteName: suiteName) {
            clearTestUserDefaults(testDefaults)
        }

        try? SharedTestCoreDataStack.shared.clearAllData()
        testContext?.reset()
        testContext = nil
        testStore = nil
        team1 = nil
        team2 = nil
        super.tearDown()
    }

    // MARK: - Helper Methods

    private func createTestTeam(name: String) -> Team {
        let team = Team(context: testContext)
        team.id = UUID()
        team.name = name
        team.level = 1
        team.createdDate = Date()
        try? testContext.save()
        return team
    }

    private func clearTestUserDefaults(_ defaults: UserDefaults) {
        let dictionary = defaults.dictionaryRepresentation()
        for key in dictionary.keys {
            if key.hasPrefix("routineScript.") || key.hasPrefix("routineScriptDifficulty.") {
                defaults.removeObject(forKey: key)
            }
        }
        defaults.synchronize()
    }

    private func teamIdentifier(for team: Team) -> String {
        if let explicitID = team.id?.uuidString {
            return explicitID
        }
        return team.objectID.uriRepresentation().absoluteString
    }

    // MARK: - Basic Persistence Tests

    func test_GivenNewViewModel_WhenSectionsAreCreated_ThenDataPersists() {
        // Given: A new view model with no existing data
        let viewModel = RoutineScriptViewModel(team: team1, store: testStore)

        // When: Add sections and modify counts
        viewModel.addSection()
        viewModel.addSection()

        // Modify counts in first section
        if !viewModel.sections.isEmpty {
            var firstSection = viewModel.sections[0]
            firstSection.counts["Stunts"] = 5
            firstSection.counts["Pyramid"] = 3
            viewModel.sections[0] = firstSection
        }

        let expectedSections = viewModel.sections

        // Create a new view model instance (simulating app restart)
        let newViewModel = RoutineScriptViewModel(team: team1, store: testStore)

        // Then: Data should persist
        XCTAssertEqual(
            newViewModel.sections.count, expectedSections.count, "Section count should persist")
        XCTAssertEqual(newViewModel.sections[0].counts["Stunts"], 5, "Stunt count should persist")
        XCTAssertEqual(
            newViewModel.sections[0].counts["Pyramid"], 3, "Pyramid count should persist")
    }

    func test_GivenMultipleTeams_WhenDataIsSaved_ThenDataIsIsolated() {
        // Given: Two teams with different script data
        let viewModel1 = RoutineScriptViewModel(team: team1, store: testStore)
        let viewModel2 = RoutineScriptViewModel(team: team2, store: testStore)

        // When: Add different sections to each team
        viewModel1.addSection()
        if !viewModel1.sections.isEmpty {
            var section1 = viewModel1.sections[0]
            section1.title = "Team 1 Section"
            section1.counts["Stunts"] = 10
            viewModel1.sections[0] = section1
        }
        let expectedCountTeam1 = viewModel1.sections.count

        viewModel2.addSection()
        if !viewModel2.sections.isEmpty {
            var section2 = viewModel2.sections[0]
            section2.title = "Team 2 Section"
            section2.counts["Stunts"] = 20
            viewModel2.sections[0] = section2
        }
        let expectedCountTeam2 = viewModel2.sections.count

        // Create new view models (simulating app restart)
        let newViewModel1 = RoutineScriptViewModel(team: team1, store: testStore)
        let newViewModel2 = RoutineScriptViewModel(team: team2, store: testStore)

        // Then: Each team's data should be isolated
        XCTAssertEqual(
            newViewModel1.sections.count, expectedCountTeam1, "Team 1 section count should persist")
        XCTAssertEqual(
            newViewModel1.sections[0].title, "Team 1 Section", "Team 1 section title should persist"
        )
        XCTAssertEqual(
            newViewModel1.sections[0].counts["Stunts"], 10, "Team 1 stunt count should persist")

        XCTAssertEqual(
            newViewModel2.sections.count, expectedCountTeam2, "Team 2 section count should persist")
        XCTAssertEqual(
            newViewModel2.sections[0].title, "Team 2 Section", "Team 2 section title should persist"
        )
        XCTAssertEqual(
            newViewModel2.sections[0].counts["Stunts"], 20, "Team 2 stunt count should persist")
    }

    // MARK: - Section Management Persistence Tests

    func test_GivenSectionsExist_WhenSectionIsDeleted_ThenDeletionPersists() {
        // Given: View model with multiple sections
        let viewModel = RoutineScriptViewModel(team: team1, store: testStore)
        viewModel.addSection()
        viewModel.addSection()
        viewModel.addSection()

        let sectionToDelete = viewModel.sections[1].id
        let expectedCount = viewModel.sections.count - 1

        // When: Delete a section
        viewModel.removeSection(sectionToDelete)

        // Create new view model (simulating app restart)
        let newViewModel = RoutineScriptViewModel(team: team1, store: testStore)

        // Then: Deletion should persist
        XCTAssertEqual(
            newViewModel.sections.count, expectedCount, "Section count should reflect deletion")
        XCTAssertFalse(
            newViewModel.sections.contains { $0.id == sectionToDelete },
            "Deleted section should not exist")
    }

    func test_GivenSectionsExist_WhenSectionsAreReordered_ThenOrderPersists() {
        // Given: View model with multiple sections
        let viewModel = RoutineScriptViewModel(team: team1, store: testStore)
        viewModel.addSection()
        viewModel.addSection()
        viewModel.addSection()

        // Set unique titles to track order
        viewModel.sections[0].title = "First"
        viewModel.sections[1].title = "Second"
        viewModel.sections[2].title = "Third"

        // When: Move section down
        let secondSectionID = viewModel.sections[1].id
        viewModel.moveSectionDown(secondSectionID)

        // Create new view model (simulating app restart)
        let newViewModel = RoutineScriptViewModel(team: team1, store: testStore)

        // Then: Order should persist
        XCTAssertEqual(newViewModel.sections[0].title, "First", "First section should remain first")
        XCTAssertEqual(
            newViewModel.sections[1].title, "Third", "Third section should be second after move")
        XCTAssertEqual(
            newViewModel.sections[2].title, "Second", "Second section should be third after move")
    }

    func test_GivenSectionsExist_WhenSectionIsInserted_ThenInsertionPersists() {
        // Given: View model with sections
        let viewModel = RoutineScriptViewModel(team: team1, store: testStore)
        viewModel.addSection()
        viewModel.addSection()

        viewModel.sections[0].title = "First"
        viewModel.sections[1].title = "Third"

        // When: Insert section between existing sections
        viewModel.addSection(after: viewModel.sections[0].id)
        viewModel.sections[1].title = "Second"
        let expectedCount = viewModel.sections.count

        // Create new view model (simulating app restart)
        let newViewModel = RoutineScriptViewModel(team: team1, store: testStore)

        // Then: Insertion should persist
        XCTAssertEqual(newViewModel.sections.count, expectedCount, "Section count should persist")
        XCTAssertEqual(newViewModel.sections[0].title, "First", "First section should remain first")
        XCTAssertEqual(
            newViewModel.sections[1].title, "Second", "Inserted section should be second")
        XCTAssertEqual(newViewModel.sections[2].title, "Third", "Third section should be third")
    }

    // MARK: - Difficulty Checklist Tests

    func test_GivenNewViewModel_WhenDifficultyPlanLoads_ThenTemplateOrderIsPreserved() {
        // Given
        let viewModel = RoutineScriptViewModel(team: team1, store: testStore)

        // When
        let loadedTypes = viewModel.difficultyCategories.map(\.type)
        let expectedTypes = RoutineDifficultyCategoryType.allCases

        // Then
        XCTAssertEqual(
            loadedTypes, expectedTypes, "Difficulty categories should follow the template order")
        XCTAssertFalse(
            viewModel.difficultyCategories.isEmpty, "Difficulty categories should not be empty")

        // Sanity check skill slots align with template
        let template = UnitedDifficultyTemplate.defaultCategories()
        XCTAssertEqual(
            viewModel.difficultyCategories.first?.skillSlots.count, template.first?.skillSlots.count
        )
    }

    func test_GivenChecklistIsEdited_WhenReloaded_ThenDifficultyPlanPersists() {
        // Given
        var viewModel = RoutineScriptViewModel(team: team1, store: testStore)
        XCTAssertFalse(
            viewModel.difficultyCategories.isEmpty, "Difficulty categories should exist for editing"
        )

        // When: update slot + participation driver
        if var firstCategory = viewModel.difficultyCategories.first {
            if !firstCategory.skillSlots.isEmpty {
                firstCategory.skillSlots[0].skillName = "Inverted to Immediate Stretch"
            }
            if var driver = firstCategory.participationDriver {
                driver.selectedRequirement = .most
                driver.skillName = "Elite Ball-Up Tick-Tock"
                firstCategory.participationDriver = driver
            }
            viewModel.difficultyCategories[0] = firstCategory
        }

        // Simulate reload
        viewModel = RoutineScriptViewModel(team: team1, store: testStore)

        // Then
        guard let persistedCategory = viewModel.difficultyCategories.first else {
            return XCTFail("Expected persisted category")
        }

        XCTAssertEqual(
            persistedCategory.skillSlots.first?.skillName,
            "Inverted to Immediate Stretch",
            "Skill slot text should persist"
        )
        XCTAssertEqual(
            persistedCategory.participationDriver?.selectedRequirement,
            .most,
            "Participation selection should persist"
        )
        XCTAssertEqual(
            persistedCategory.participationDriver?.skillName,
            "Elite Ball-Up Tick-Tock",
            "Driver skill text should persist"
        )
    }

    func test_GivenDifficultyTemplate_WhenInspectingStunts_ThenUnitedRequirementsAreRepresented() {
        // Given
        let template = UnitedDifficultyTemplate.defaultCategories()

        // When
        guard let stunts = template.first(where: { $0.type == .stunts }) else {
            return XCTFail("Expected stunts category in template")
        }

        // Then
        XCTAssertEqual(stunts.skillSlots.count, 4, "Stunts should track four elite/advanced slots")
        XCTAssertEqual(
            stunts.skillSlots.lazy.filter { $0.requiredTier == .elite }.count, 3,
            "Three elite slots are expected")
        XCTAssertEqual(
            stunts.skillSlots.lazy.filter { $0.requiredTier == .advanced }.count, 1,
            "One advanced slot is expected")
        XCTAssertTrue(
            stunts.skillSlots.allSatisfy { $0.requiredParticipation == .most },
            "Stunts slots require MOST participation")

        XCTAssertNotNil(stunts.participationDriver, "Stunts require a max-participation driver")
        XCTAssertEqual(
            stunts.participationDriver?.selectedRequirement, .max,
            "Driver defaults to MAX participation")
        XCTAssertEqual(stunts.participationDriver?.label, "Max Participation Skill")
    }

    func test_GivenDifficultyTemplate_WhenInspectingTumblingBuckets_ThenChecklistMatchesScoreSheet() {
        // Given
        let template = UnitedDifficultyTemplate.defaultCategories()

        guard let standing = template.first(where: { $0.type == .standingTumbling }) else {
            return XCTFail("Expected standing tumbling category")
        }
        guard let running = template.first(where: { $0.type == .runningTumbling }) else {
            return XCTFail("Expected running tumbling category")
        }

        // Standing tumbling expectations
        XCTAssertEqual(
            standing.skillSlots.count, 2, "Standing tumbling should capture two DoD buckets")
        XCTAssertEqual(
            standing.skillSlots.first?.requiredParticipation, .most,
            "Bucket A targets MOST participation")
        XCTAssertEqual(
            standing.skillSlots.last?.requiredParticipation, .majority,
            "Bucket B targets MAJORITY participation")
        XCTAssertEqual(standing.participationDriver?.label, "Standing MPD Skill")
        XCTAssertEqual(
            standing.participationDriver?.selectedRequirement, .max,
            "MPD should target MAX participation by default")

        // Running tumbling expectations
        XCTAssertEqual(
            running.skillSlots.count, 2, "Running tumbling should capture two elite passes")
        XCTAssertEqual(running.skillSlots.first?.requiredParticipation, .most)
        XCTAssertEqual(running.skillSlots.last?.requiredParticipation, .majority)
        XCTAssertEqual(running.participationDriver?.label, "Running MPD Skill")
        XCTAssertEqual(running.participationDriver?.selectedRequirement, .max)
    }

    // MARK: - Category Normalization Tests

    func test_GivenOldDataWithMissingCategories_WhenLoaded_ThenMissingCategoriesAreAdded() {
        // Given: Old data with only some categories
        let oldSection = RoutineScriptSection(
            title: "Test Section",
            counts: ["Stunts": 5, "Pyramid": 3]  // Missing other categories
        )
        let teamID = teamIdentifier(for: team1)
        testStore.save([oldSection], for: teamID)

        // When: Load with all categories
        let viewModel = RoutineScriptViewModel(team: team1, store: testStore)

        // Then: Missing categories should be added with 0 counts
        XCTAssertEqual(viewModel.sections.count, 1, "Should have 1 section")
        let section = viewModel.sections[0]

        // Verify all categories exist
        let categoryNames = viewModel.categories.map(\.name)
        for categoryName in categoryNames {
            XCTAssertNotNil(section.counts[categoryName], "Category \(categoryName) should exist")
        }

        // Verify existing counts are preserved
        XCTAssertEqual(section.counts["Stunts"], 5, "Existing Stunts count should be preserved")
        XCTAssertEqual(section.counts["Pyramid"], 3, "Existing Pyramid count should be preserved")

        // Verify missing categories default to 0
        XCTAssertEqual(section.counts["Tosses"], 0, "Missing Tosses should default to 0")
        XCTAssertEqual(
            section.counts["Running Tumbling"], 0, "Missing Running Tumbling should default to 0")
    }

    // MARK: - Count Modification Persistence Tests

    func test_GivenSectionExists_WhenCountIsModified_ThenModificationPersists() {
        // Given: View model with a section
        let viewModel = RoutineScriptViewModel(team: team1, store: testStore)
        viewModel.addSection()

        // When: Modify counts multiple times
        if !viewModel.sections.isEmpty {
            var section = viewModel.sections[0]
            section.counts["Stunts"] = 5
            section.counts["Pyramid"] = 3
            section.counts["Tosses"] = 2
            viewModel.sections[0] = section
        }

        // Create new view model (simulating app restart)
        let newViewModel = RoutineScriptViewModel(team: team1, store: testStore)

        // Then: All modifications should persist
        XCTAssertEqual(newViewModel.sections[0].counts["Stunts"], 5, "Stunts count should persist")
        XCTAssertEqual(
            newViewModel.sections[0].counts["Pyramid"], 3, "Pyramid count should persist")
        XCTAssertEqual(newViewModel.sections[0].counts["Tosses"], 2, "Tosses count should persist")
    }

    func test_GivenSectionExists_WhenCountIsSetToZero_ThenZeroPersists() {
        // Given: View model with a section that has counts
        let viewModel = RoutineScriptViewModel(team: team1, store: testStore)
        viewModel.addSection()

        if !viewModel.sections.isEmpty {
            var section = viewModel.sections[0]
            section.counts["Stunts"] = 5
            viewModel.sections[0] = section
        }

        // When: Set count back to zero
        if !viewModel.sections.isEmpty {
            var section = viewModel.sections[0]
            section.counts["Stunts"] = 0
            viewModel.sections[0] = section
        }

        // Create new view model (simulating app restart)
        let newViewModel = RoutineScriptViewModel(team: team1, store: testStore)

        // Then: Zero should persist
        XCTAssertEqual(newViewModel.sections[0].counts["Stunts"], 0, "Zero count should persist")
    }

    // MARK: - Notes Persistence Tests

    func test_GivenSectionExists_WhenNotesAreAdded_ThenNotesPersist() {
        // Given: View model with a section
        let viewModel = RoutineScriptViewModel(team: team1, store: testStore)
        viewModel.addSection()

        // When: Add notes
        if !viewModel.sections.isEmpty {
            viewModel.sections[0].notes = "Test notes for this section"
        }

        // Create new view model (simulating app restart)
        let newViewModel = RoutineScriptViewModel(team: team1, store: testStore)

        // Then: Notes should persist
        XCTAssertEqual(
            newViewModel.sections[0].notes, "Test notes for this section", "Notes should persist")
    }

    func test_GivenSectionWithNotes_WhenNotesAreCleared_ThenEmptyNotesPersist() {
        // Given: View model with a section that has notes
        let viewModel = RoutineScriptViewModel(team: team1, store: testStore)
        viewModel.addSection()

        if !viewModel.sections.isEmpty {
            viewModel.sections[0].notes = "Original notes"
        }

        // When: Clear notes
        if !viewModel.sections.isEmpty {
            viewModel.sections[0].notes = ""
        }

        // Create new view model (simulating app restart)
        let newViewModel = RoutineScriptViewModel(team: team1, store: testStore)

        // Then: Empty notes should persist
        XCTAssertEqual(newViewModel.sections[0].notes, "", "Empty notes should persist")
    }

    // MARK: - Title Modification Persistence Tests

    func test_GivenSectionExists_WhenTitleIsModified_ThenTitlePersists() {
        // Given: View model with a section
        let viewModel = RoutineScriptViewModel(team: team1, store: testStore)
        viewModel.addSection()

        // When: Modify title
        if !viewModel.sections.isEmpty {
            viewModel.sections[0].title = "Custom Section Name"
        }

        // Create new view model (simulating app restart)
        let newViewModel = RoutineScriptViewModel(team: team1, store: testStore)

        // Then: Title should persist
        XCTAssertEqual(
            newViewModel.sections[0].title, "Custom Section Name", "Title should persist")
    }

    // MARK: - Edge Case Tests

    func test_GivenNoSections_WhenSectionsAreAdded_ThenDefaultSectionsAreCreated() {
        // Given: New view model with no existing data
        let viewModel = RoutineScriptViewModel(team: team1, store: testStore)

        // When: Load sections (should create defaults)
        // Note: ViewModel automatically creates default sections on init if none exist

        // Then: Should have default sections
        XCTAssertFalse(viewModel.sections.isEmpty, "Should have default sections")
        XCTAssertGreaterThan(
            viewModel.sections.count, 0, "Should have at least one default section")
    }

    func test_GivenAllSectionsDeleted_WhenNewSectionIsAdded_ThenSectionPersists() {
        // Given: View model with sections
        let viewModel = RoutineScriptViewModel(team: team1, store: testStore)

        // Delete all sections
        let sectionIDs = viewModel.sections.map { $0.id }
        for sectionID in sectionIDs {
            viewModel.removeSection(sectionID)
        }

        XCTAssertTrue(viewModel.sections.isEmpty, "All sections should be deleted")

        // When: Add a new section
        viewModel.addSection()

        // Create new view model (simulating app restart)
        let newViewModel = RoutineScriptViewModel(team: team1, store: testStore)

        // Then: New section should persist
        XCTAssertEqual(newViewModel.sections.count, 1, "New section should persist")
    }

    func test_GivenRapidChanges_WhenDataIsSaved_ThenAllChangesPersist() {
        // Given: View model with a section
        let viewModel = RoutineScriptViewModel(team: team1, store: testStore)
        viewModel.addSection()

        // When: Make rapid changes
        for i in 0..<10 {
            if !viewModel.sections.isEmpty {
                var section = viewModel.sections[0]
                section.counts["Stunts"] = i
                section.title = "Section \(i)"
                viewModel.sections[0] = section
            }
        }

        // Create new view model (simulating app restart)
        let newViewModel = RoutineScriptViewModel(team: team1, store: testStore)

        // Then: Final state should persist
        XCTAssertEqual(newViewModel.sections[0].counts["Stunts"], 9, "Final count should persist")
        XCTAssertEqual(newViewModel.sections[0].title, "Section 9", "Final title should persist")
    }

    // MARK: - Totals Calculation Tests

    func test_GivenSectionsWithCounts_WhenTotalsAreCalculated_ThenTotalsAreCorrect() {
        // Given: View model with skill groups set
        let viewModel = RoutineScriptViewModel(team: team1, store: testStore)

        // Set skill group counts for stunts category
        if var stuntsCategory = viewModel.difficultyCategories.first(where: { $0.type == .stunts }) {
            // Update skill groups with new counts
            var updatedSkillGroups = stuntsCategory.skillGroups
            if updatedSkillGroups.count >= 2 {
                updatedSkillGroups[0] = SkillGroupEntry(
                    skillName: updatedSkillGroups[0].skillName, participantCount: 5)
                updatedSkillGroups[1] = SkillGroupEntry(
                    skillName: updatedSkillGroups[1].skillName, participantCount: 3)
            } else {
                // Ensure we have at least 2 skill groups
                updatedSkillGroups = [
                    SkillGroupEntry(skillName: "", participantCount: 5),
                    SkillGroupEntry(skillName: "", participantCount: 3),
                ]
            }
            stuntsCategory.skillGroups = updatedSkillGroups
            if let index = viewModel.difficultyCategories.firstIndex(where: { $0.type == .stunts }) {
                viewModel.difficultyCategories[index] = stuntsCategory
            }
        }

        // When: Calculate totals
        let totals = viewModel.totalsByCategory
        let stuntsTotal = totals.first { $0.category.name == "Stunts" }?.total ?? 0

        // Then: Totals should be correct
        XCTAssertEqual(stuntsTotal, 8, "Stunts total should be 5 + 3 = 8")
        XCTAssertEqual(viewModel.totalPlannedSkills, 8, "Total planned skills should be 8")
    }

    // MARK: - Reset Functionality Tests

    func test_GivenModifiedSections_WhenResetToDefaults_ThenDefaultsPersist() {
        // Given: View model with modified sections
        let viewModel = RoutineScriptViewModel(team: team1, store: testStore)
        viewModel.addSection()

        if !viewModel.sections.isEmpty {
            var section = viewModel.sections[0]
            section.title = "Custom Title"
            section.counts["Stunts"] = 10
            section.notes = "Custom notes"
            viewModel.sections[0] = section
        }

        // When: Reset to defaults
        viewModel.resetToDefaults()

        // Create new view model (simulating app restart)
        let newViewModel = RoutineScriptViewModel(team: team1, store: testStore)

        // Then: Defaults should persist
        XCTAssertGreaterThan(newViewModel.sections.count, 0, "Should have default sections")
        // Verify first section has default title (from SkillSectionService.commonSections)
        XCTAssertFalse(
            newViewModel.sections[0].title.isEmpty, "Default section should have a title")
    }

    // MARK: - Team Identifier Stability Tests

    func test_GivenTeamWithID_WhenDataIsSaved_ThenIdentifierUsesUUID() {
        // Given: Team with explicit ID
        let team = createTestTeam(name: "Team With ID")
        // Verify team has ID
        XCTAssertNotNil(team.id, "Team should have an ID")

        let viewModel = RoutineScriptViewModel(team: team, store: testStore)
        viewModel.addSection()
        let expectedCount = viewModel.sections.count

        // When: Load data using same team
        let newViewModel = RoutineScriptViewModel(team: team, store: testStore)

        // Then: Data should be accessible
        XCTAssertEqual(
            newViewModel.sections.count, expectedCount,
            "Data should be accessible using UUID identifier")
    }

    func test_GivenTeamWithoutID_WhenDataIsSaved_ThenIdentifierUsesObjectID() {
        // Given: Team without explicit ID (using objectID)
        let team = Team(context: testContext)
        team.name = "Team Without ID"
        team.level = 1
        team.createdDate = Date()
        // Note: team.id is nil
        try? testContext.save()

        let viewModel = RoutineScriptViewModel(team: team, store: testStore)
        viewModel.addSection()
        let expectedCount = viewModel.sections.count

        // When: Load data using same team
        let newViewModel = RoutineScriptViewModel(team: team, store: testStore)

        // Then: Data should be accessible using objectID
        XCTAssertEqual(
            newViewModel.sections.count, expectedCount,
            "Data should be accessible using objectID identifier")
    }

    // MARK: - Skill Renaming Data Loss Regression Tests

    func test_GivenExistingSkill_WhenRenamed_ThenDefinitionIdPreservesIdentity() async {
        // Given: A ViewModel with a skill in difficulty categories
        let viewModel = RoutineScriptViewModel(team: team1, store: testStore, coreDataService: BaseCoreDataService(context: testContext))
        
        // Setup initial skill
        let skillName = "Full Up"
        let newId = UUID()
        
        if var stuntsCategory = viewModel.difficultyCategories.first(where: { $0.type == .stunts }) {
            stuntsCategory.skillGroups[0] = SkillGroupEntry(
                id: newId,
                definitionId: newId, // Simulate established identity
                skillName: skillName,
                participantCount: 5
            )
            if let index = viewModel.difficultyCategories.firstIndex(where: { $0.type == .stunts }) {
                viewModel.difficultyCategories[index] = stuntsCategory
            }
        }
        
        // Force persistence to trigger sync
        viewModel.forcePersistence()
        
        // Wait for sync
        try? await Task.sleep(nanoseconds: 1_000_000_000)
        
        // Verify Core Data Entity created with correct ID
        let fetchRequest = NSFetchRequest<Skill>(entityName: "Skill")
        fetchRequest.predicate = NSPredicate(format: "definitionId == %@", newId as CVarArg)
        var skills = try? testContext.fetch(fetchRequest)
        XCTAssertEqual(skills?.count, 5, "Should have created 5 instances of Full Up")
        XCTAssertEqual(skills?.first?.name, "Full Up")
        
        // When: Rename the skill in ViewModel
        let renamedSkillName = "Full Up Switch Up"
        if var stuntsCategory = viewModel.difficultyCategories.first(where: { $0.type == .stunts }) {
            // Update name, keep same definitionId
            stuntsCategory.skillGroups[0].skillName = renamedSkillName
            if let index = viewModel.difficultyCategories.firstIndex(where: { $0.type == .stunts }) {
                viewModel.difficultyCategories[index] = stuntsCategory
            }
        }
        
        viewModel.forcePersistence()
        try? await Task.sleep(nanoseconds: 1_000_000_000)
        
        // Then: Core Data entities should be UPDATED, not deleted/recreated
        // Verify we still have 5 skills with that definition ID
        skills = try? testContext.fetch(fetchRequest)
        XCTAssertEqual(skills?.count, 5, "Skill count should remain constant")
        
        // Verify names updated
        let allUpdated = skills?.allSatisfy { $0.name == renamedSkillName } ?? false
        XCTAssertTrue(allUpdated, "All skill instances should be renamed to \(renamedSkillName)")
        
        // Verify no old "Full Up" skills exist (orphaned)
        let oldNameRequest = NSFetchRequest<Skill>(entityName: "Skill")
        oldNameRequest.predicate = NSPredicate(format: "name == %@", skillName)
        let oldSkills = try? testContext.fetch(oldNameRequest)
        XCTAssertTrue(oldSkills?.isEmpty ?? true, "Old skill names should not exist")
    }

    func test_GivenUnassignedSkillInstances_WhenMappedFromCoreData_ThenParticipantCountPreservesThrownCount() {
        // Given: Two stunt skill instances with no assigned stunt groups yet
        let category = SkillCategory(context: testContext)
        category.name = "Stunts"

        let firstSkill = Skill(context: testContext)
        firstSkill.name = "Full Up"
        firstSkill.category = category

        let secondSkill = Skill(context: testContext)
        secondSkill.name = "Full Up"
        secondSkill.category = category

        try? testContext.save()

        let mapper = RoutineScriptFromCoreDataMapper(team: team1, mainContext: testContext)

        // When: Mapping skills into difficulty categories
        let categories = mapper.buildCategoriesFromSkills([firstSkill, secondSkill])
        let stuntsCategory = categories.first { $0.type == .stunts }
        let fullUpGroup = stuntsCategory?.skillGroups.first { $0.skillName == "Full Up" }

        // Then: Planned count keeps instance count even before "who/where" assignment is completed
        XCTAssertEqual(fullUpGroup?.participantCount, 2, "Participant count should preserve thrown count")
        XCTAssertEqual(fullUpGroup?.unassignedCount, 2, "Both instances should still be marked unassigned")
    }
}
