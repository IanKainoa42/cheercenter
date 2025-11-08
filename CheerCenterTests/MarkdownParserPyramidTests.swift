import XCTest
@testable import CheerCenter

final class MarkdownParserPyramidTests: XCTestCase {
    func testParsePyramidSkillsProducesPyramidCategory() {
        let markdown = """
        ## PYRAMID
        
        ### STRUCTURES & CONNECTIONS
        
        #### LEVEL SKILLS
        - Braced prep sequence
        
        #### ADVANCED SKILLS
        - Braced full-up release
        
        #### ELITE SKILLS
        - Rewind to extended lib
        """
        
        let skills = MarkdownParser.parseSkills(from: markdown, level: 4)
        XCTAssertEqual(skills.count, 3, "Expected three skills parsed from markdown")
        XCTAssertTrue(skills.allSatisfy { $0.category == "Pyramid" })
        XCTAssertEqual(skills.first?.difficulty, "Level Appropriate")
        XCTAssertEqual(skills[1].difficulty, "Advanced Level Appropriate")
        XCTAssertEqual(skills[2].difficulty, "Elite Level Appropriate")
    }
}
