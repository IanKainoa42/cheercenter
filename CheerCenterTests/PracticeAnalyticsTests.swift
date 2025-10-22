import XCTest
@testable import CheerCenter

final class PracticeAnalyticsTests: XCTestCase {
    func testSkillSummariesRankBySeverity() {
        let records = [
            SkillPerformanceRecord(skillName: "Lib", athleteName: "Taylor", status: .buildingFall, deduction: 0.75),
            SkillPerformanceRecord(skillName: "Lib", athleteName: "Harper", status: .buildingBobble, deduction: 0.25),
            SkillPerformanceRecord(skillName: "Toss", athleteName: nil, status: .athleteFall, deduction: 0.15),
        ]

        let summaries = PracticeAnalytics.summariesBySkill(for: records)
        XCTAssertEqual(summaries.first?.skillName, "Lib")
        XCTAssertEqual(summaries.first?.majorFaults, 1)
        XCTAssertEqual(summaries.first?.attempts, 2)
    }

    func testAthleteSummariesHighlightLoad() {
        let records = [
            SkillPerformanceRecord(skillName: "Standing Full", athleteName: "Sam", status: .buildingFall, deduction: 0.75),
            SkillPerformanceRecord(skillName: "Standing Full", athleteName: "Sam", status: .hit, deduction: 0.0),
            SkillPerformanceRecord(skillName: "Running Full", athleteName: "Jordan", status: .athleteFall, deduction: 0.15),
        ]

        let athleteSummaries = PracticeAnalytics.summariesByAthlete(for: records)
        XCTAssertEqual(athleteSummaries.first?.athleteName, "Sam")
        XCTAssertEqual(athleteSummaries.first?.attempts, 2)
        XCTAssertEqual(athleteSummaries.first?.totalDeduction, 0.75)
    }

    func testTotalsComputeHitRate() {
        let records = [
            SkillPerformanceRecord(skillName: "Jump", athleteName: nil, status: .hit, deduction: 0),
            SkillPerformanceRecord(skillName: "Jump", athleteName: nil, status: .buildingFall, deduction: 0.75),
        ]

        let totals = PracticeAnalytics.totals(for: records)
        XCTAssertEqual(totals.attempts, 2)
        XCTAssertEqual(totals.majorFaults, 1)
        XCTAssertEqual(totals.totalDeduction, 0.75)
        XCTAssertEqual(totals.hitRate, 0.5)
    }
}
