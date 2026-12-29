import CheerRulesKit
import XCTest

@testable import CheerCenter

@MainActor
final class OfficialSkillPickerViewModelTests: XCTestCase {
    var viewModel: OfficialSkillPickerViewModel!

    override func setUp() {
        super.setUp()
        // Initialize with team level 1
        viewModel = OfficialSkillPickerViewModel(teamLevel: 1)

        // Populate with mock skills for testing
        // Note: ID is auto-generated in init based on name, difficulty, category
        viewModel.allSkills = [
            OfficialSkill(
                name: "Level 1 Stunt", difficulty: "Level Appropriate", isSequence: false,
                category: "Stunt",
                level: 1, tags: [.stunt]),
            OfficialSkill(
                name: "Level 1 Jump", difficulty: "Level Appropriate", isSequence: false,
                category: "Jump",
                level: 1, tags: [.jump]),
            OfficialSkill(
                name: "Advanced Stunt", difficulty: "Advanced", isSequence: false,
                category: "Stunt",
                level: 1, tags: [.stunt]),
        ]
    }

    override func tearDown() {
        viewModel = nil
        super.tearDown()
    }

    // MARK: - Selection Tests

    func testToggleSelection() {
        let skill = viewModel.allSkills[0]

        // Initial state
        XCTAssertTrue(viewModel.selectedSkills.isEmpty)

        // Toggle on
        viewModel.toggleSelection(skill)
        XCTAssertTrue(viewModel.selectedSkills.contains(skill.id))
        XCTAssertEqual(viewModel.selectedSkills.count, 1)

        // Toggle off
        viewModel.toggleSelection(skill)
        XCTAssertTrue(viewModel.selectedSkills.isEmpty)
    }

    func testSelectAll() {
        // Test Select All (Global)
        viewModel.selectAll(in: nil)
        XCTAssertEqual(viewModel.selectedSkills.count, 3)

        // Clear
        viewModel.clearSelection()
        XCTAssertTrue(viewModel.selectedSkills.isEmpty)

        // Test Select All (Category)
        viewModel.selectAll(in: "Stunt")
        XCTAssertEqual(viewModel.selectedSkills.count, 2)

        // Verify by checking known properties of selected items (since IDs are generated)
        let selectedItems = viewModel.allSkills.filter { viewModel.selectedSkills.contains($0.id) }
        XCTAssertTrue(selectedItems.contains { $0.name == "Level 1 Stunt" })
        XCTAssertTrue(selectedItems.contains { $0.name == "Advanced Stunt" })
        XCTAssertFalse(selectedItems.contains { $0.name == "Level 1 Jump" })
    }

    // MARK: - Stunt Filter Tests

    func testStuntOnlyMode() {
        // Enable stunt only mode
        viewModel.isStuntOnlyMode = true

        let filtered = viewModel.filteredSkills
        XCTAssertEqual(filtered.count, 2)  // Should only have Stunt items
        XCTAssertTrue(filtered.contains { $0.name == "Level 1 Stunt" })
        XCTAssertTrue(filtered.contains { $0.name == "Advanced Stunt" })
        XCTAssertFalse(filtered.contains { $0.name == "Level 1 Jump" })
    }

    func testStandardFiltering() {
        // Ensure standard filtering still works
        viewModel.filterOptions.category = .jump

        let filtered = viewModel.filteredSkills
        XCTAssertEqual(filtered.count, 1)
        XCTAssertEqual(filtered.first?.name, "Level 1 Jump")
    }

    func testCombinedFiltering() {
        // Stunt Mode + Difficulty Filter
        viewModel.isStuntOnlyMode = true
        viewModel.filterOptions.difficultyLevel = .levelAppropriate

        let filtered = viewModel.filteredSkills
        XCTAssertEqual(filtered.count, 1)
        XCTAssertEqual(filtered.first?.name, "Level 1 Stunt")  // Level 1 Stunt matches both
    }
}
