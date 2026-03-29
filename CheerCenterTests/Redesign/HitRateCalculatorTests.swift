import XCTest
@testable import CheerCenter

final class HitRateCalculatorTests: XCTestCase {

    func test_GivenBobbleString_WhenCreatingMistakeType_ThenReturnsBobble() {
        XCTAssertEqual(MistakeType(rawValue: "bobble"), .bobble)
    }

    func test_GivenFallString_WhenCreatingMistakeType_ThenReturnsFall() {
        XCTAssertEqual(MistakeType(rawValue: "fall"), .fall)
    }

    func test_GivenMajorFallString_WhenCreatingMistakeType_ThenReturnsMajorFall() {
        XCTAssertEqual(MistakeType(rawValue: "majorFall"), .majorFall)
    }

    func test_GivenNoMistakes_WhenCalculatingHitRate_ThenReturns100Percent() {
        let result = HitRateCalculator.hitRate(totalSkillSlots: 10, mistakes: [])
        XCTAssertEqual(result, 1.0, accuracy: 0.001)
    }

    func test_Given2MistakesOf10_WhenCalculatingHitRate_ThenReturns80Percent() {
        let mistakes: [HitRateCalculator.MistakeEntry] = [
            .init(sectionName: "Stunts", skillName: "Liberty", mistakeType: .bobble),
            .init(sectionName: "Stunts", skillName: "Heel Stretch", mistakeType: .fall),
        ]
        let result = HitRateCalculator.hitRate(totalSkillSlots: 10, mistakes: mistakes)
        XCTAssertEqual(result, 0.8, accuracy: 0.001)
    }

    func test_GivenZeroTotalSlots_WhenCalculatingHitRate_ThenReturnsZero() {
        let result = HitRateCalculator.hitRate(totalSkillSlots: 0, mistakes: [])
        XCTAssertEqual(result, 0.0, accuracy: 0.001)
    }

    func test_GivenMistakesInMultipleSections_WhenCalculatingBySection_ThenRatesAreCorrect() {
        let mistakes: [HitRateCalculator.MistakeEntry] = [
            .init(sectionName: "Stunts", skillName: "Liberty", mistakeType: .bobble),
            .init(sectionName: "Pyramids", skillName: "2-2-1", mistakeType: .fall),
        ]
        let sectionSlots = ["Stunts": 4, "Pyramids": 3, "Tumbling": 5]
        let rates = HitRateCalculator.hitRatesBySection(sectionSlots: sectionSlots, mistakes: mistakes)

        XCTAssertEqual(rates["Stunts"]!, 0.75, accuracy: 0.001)
        XCTAssertEqual(rates["Pyramids"]!, 2.0 / 3.0, accuracy: 0.001)
        XCTAssertEqual(rates["Tumbling"]!, 1.0, accuracy: 0.001)
    }
}
