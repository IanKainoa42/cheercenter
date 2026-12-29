import CheerRulesKit
import XCTest

@testable import CheerCenter

final class MarkdownParserScoringCategoryTests: XCTestCase {

    // MARK: - mapScoringCategory tests

    func test_GivenStuntsSection_WhenMappingScoringCategory_ThenReturnsStunts() {
        let result = MarkdownParser.mapScoringCategory(section: "STUNTS")
        XCTAssertEqual(result, .stunts)
    }

    func test_GivenStandingTumblingSection_WhenMappingScoringCategory_ThenReturnsStandingTumbling() {
        let result = MarkdownParser.mapScoringCategory(section: "STANDING TUMBLING")
        XCTAssertEqual(result, .standingTumbling)
    }

    func test_GivenRunningTumblingSection_WhenMappingScoringCategory_ThenReturnsRunningTumbling() {
        let result = MarkdownParser.mapScoringCategory(section: "RUNNING TUMBLING")
        XCTAssertEqual(result, .runningTumbling)
    }

    func test_GivenTossesSection_WhenMappingScoringCategory_ThenReturnsTosses() {
        let result = MarkdownParser.mapScoringCategory(section: "TOSSES")
        XCTAssertEqual(result, .tosses)
    }

    func test_GivenPyramidSection_WhenMappingScoringCategory_ThenReturnsPyramid() {
        let result = MarkdownParser.mapScoringCategory(section: "PYRAMID")
        XCTAssertEqual(result, .pyramid)
    }

    func test_GivenNilSection_WhenMappingScoringCategory_ThenReturnsNil() {
        let result = MarkdownParser.mapScoringCategory(section: nil)
        XCTAssertNil(result)
    }

    func test_GivenUnknownSection_WhenMappingScoringCategory_ThenReturnsNil() {
        let result = MarkdownParser.mapScoringCategory(section: "JUMPS")
        XCTAssertNil(result)
    }

    // MARK: - parseSkills scoringCategory tests

    func test_GivenStuntsMarkdown_WhenParsingSkills_ThenSkillHasStuntsScoringCategory() {
        let markdown = """
        ## Stunts
        - Extended Liberty
        """
        let skills = MarkdownParser.parseSkills(from: markdown, level: 3)
        XCTAssertEqual(skills.first?.scoringCategory, .stunts)
    }

    func test_GivenStandingTumblingMarkdown_WhenParsingSkills_ThenSkillHasStandingTumblingScoringCategory() {
        let markdown = """
        ## Standing Tumbling
        - Back Tuck
        """
        let skills = MarkdownParser.parseSkills(from: markdown, level: 3)
        XCTAssertEqual(skills.first?.scoringCategory, .standingTumbling)
    }

    func test_GivenRunningTumblingMarkdown_WhenParsingSkills_ThenSkillHasRunningTumblingScoringCategory() {
        let markdown = """
        ## Running Tumbling
        - Back Handspring Back Tuck
        """
        let skills = MarkdownParser.parseSkills(from: markdown, level: 3)
        XCTAssertEqual(skills.first?.scoringCategory, .runningTumbling)
    }

    func test_GivenTossesMarkdown_WhenParsingSkills_ThenSkillHasTossesScoringCategory() {
        let markdown = """
        ## Tosses
        - Basket Toss
        """
        let skills = MarkdownParser.parseSkills(from: markdown, level: 3)
        XCTAssertEqual(skills.first?.scoringCategory, .tosses)
    }

    func test_GivenPyramidMarkdown_WhenParsingSkills_ThenSkillHasPyramidScoringCategory() {
        let markdown = """
        ## Pyramid
        - Two-High Pyramid
        """
        let skills = MarkdownParser.parseSkills(from: markdown, level: 3)
        XCTAssertEqual(skills.first?.scoringCategory, .pyramid)
    }

    func test_GivenMultipleSections_WhenParsingSkills_ThenEachSkillGetsCorrectScoringCategory() {
        let markdown = """
        ## Stunts
        - Extended Liberty

        ## Tosses
        - Basket Toss

        ## Standing Tumbling
        - Standing Back Tuck

        ## Running Tumbling
        - Round Off Back Handspring

        ## Pyramid
        - Two-High Pyramid
        """
        let skills = MarkdownParser.parseSkills(from: markdown, level: 3)

        XCTAssertEqual(skills.count, 5)

        let stuntSkill = skills.first { $0.name == "Extended Liberty" }
        let tossSkill = skills.first { $0.name == "Basket Toss" }
        let standingSkill = skills.first { $0.name == "Standing Back Tuck" }
        let runningSkill = skills.first { $0.name == "Round Off Back Handspring" }
        let pyramidSkill = skills.first { $0.name == "Two-High Pyramid" }

        XCTAssertEqual(stuntSkill?.scoringCategory, .stunts)
        XCTAssertEqual(tossSkill?.scoringCategory, .tosses)
        XCTAssertEqual(standingSkill?.scoringCategory, .standingTumbling)
        XCTAssertEqual(runningSkill?.scoringCategory, .runningTumbling)
        XCTAssertEqual(pyramidSkill?.scoringCategory, .pyramid)
    }
}
