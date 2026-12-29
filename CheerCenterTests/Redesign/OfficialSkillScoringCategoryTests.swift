import CheerRulesKit
import XCTest

@testable import CheerCenter

final class OfficialSkillScoringCategoryTests: XCTestCase {

    // MARK: - scoringCategory property tests

    func test_GivenScoringCategoryStunts_WhenCreatingSkill_ThenScoringCategoryIsStunts() {
        let skill = OfficialSkill(
            name: "Extended Liberty",
            difficulty: "Advanced",
            isSequence: false,
            category: "Stunts",
            level: 3,
            scoringCategory: .stunts
        )

        XCTAssertEqual(skill.scoringCategory, .stunts)
    }

    func test_GivenScoringCategoryStandingTumbling_WhenCreatingSkill_ThenScoringCategoryIsStandingTumbling() {
        let skill = OfficialSkill(
            name: "Standing Back Tuck",
            difficulty: "Advanced",
            isSequence: false,
            category: "Tumbling",
            level: 3,
            scoringCategory: .standingTumbling
        )

        XCTAssertEqual(skill.scoringCategory, .standingTumbling)
    }

    func test_GivenNoScoringCategory_WhenCreatingSkill_ThenScoringCategoryIsNil() {
        let skill = OfficialSkill(
            name: "Generic Skill",
            difficulty: "Beginner",
            isSequence: false,
            category: "General",
            level: 1
        )

        XCTAssertNil(skill.scoringCategory)
    }
}
