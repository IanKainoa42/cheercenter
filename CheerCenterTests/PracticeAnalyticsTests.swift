import XCTest
@testable import CheerCenter

final class PracticeAnalyticsTests: XCTestCase {
    func testSkillSummariesRankBySeverity() {
        let records = [
            SkillPerformanceRecord(skillName: "Lib", athleteName: "Taylor", status: .fall, deduction: 1.0),
            SkillPerformanceRecord(skillName: "Lib", athleteName: "Harper", status: .bobble, deduction: 0.25),
            SkillPerformanceRecord(skillName: "Toss", athleteName: nil, status: .touchdown, deduction: 0.5)
        ]

        let summaries = PracticeAnalytics.summariesBySkill(for: records)
        XCTAssertEqual(summaries.first?.skillName, "Lib")
        XCTAssertEqual(summaries.first?.majorFaults, 1)
        XCTAssertEqual(summaries.first?.attempts, 2)
    }

    func testAthleteSummariesHighlightLoad() {
        let records = [
            SkillPerformanceRecord(skillName: "Standing Full", athleteName: "Sam", status: .fall, deduction: 1.0),
            SkillPerformanceRecord(skillName: "Standing Full", athleteName: "Sam", status: .hit, deduction: 0.0),
            SkillPerformanceRecord(skillName: "Running Full", athleteName: "Jordan", status: .touchdown, deduction: 0.5)
        ]

        let athleteSummaries = PracticeAnalytics.summariesByAthlete(for: records)
        XCTAssertEqual(athleteSummaries.first?.athleteName, "Sam")
        XCTAssertEqual(athleteSummaries.first?.attempts, 2)
        XCTAssertEqual(athleteSummaries.first?.totalDeduction, 1.0)
    }

    func testTotalsComputeHitRate() {
        let records = [
            SkillPerformanceRecord(skillName: "Jump", athleteName: nil, status: .hit, deduction: 0),
            SkillPerformanceRecord(skillName: "Jump", athleteName: nil, status: .fall, deduction: 1.0)
        ]

        let totals = PracticeAnalytics.totals(for: records)
        XCTAssertEqual(totals.attempts, 2)
        XCTAssertEqual(totals.majorFaults, 1)
        XCTAssertEqual(totals.totalDeduction, 1.0)
        XCTAssertEqual(totals.hitRate, 0.5)
    }
}
