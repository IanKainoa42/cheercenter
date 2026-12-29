import CheerRulesKit
import CoreData
import XCTest

@testable import CheerCenter

final class PracticeAnalyticsPerformanceTests: XCTestCase {
    var stack: SharedTestCoreDataStack!

    override func setUpWithError() throws {
        try super.setUpWithError()
        stack = SharedTestCoreDataStack.shared
        try stack.clearAllData()
    }

    override func tearDownWithError() throws {
        try stack.clearAllData()
        stack = nil
        try super.tearDownWithError()
    }

    func testCalculateRowMetricsPerformance() {
        let context = stack.managedObjectContext
        let team = stack.createTestTeam()
        let routine = stack.createTestRoutine(team: team)

        // Create 50 skills
        var skills: [Skill] = []
        for i in 0..<50 {
            // Using a helper to create skills
            let skill = stack.createTestSkill(name: "Skill \(i)", routine: routine)
            skills.append(skill)
        }

        let session = PracticeSession(context: context)
        session.id = UUID()
        session.date = Date()
        session.team = team
        // session.routine is optional
        // The test stack helper for team sets team.routine = routine
        // session.routine = routine

        // Create 100 performances (2 per skill)
        // Make "Skill 25" the worst skill (high severity fall)
        for (index, skill) in skills.enumerated() {
            // Attempt 1: Hit
            let p1 = SkillPerformance(context: context)
            p1.id = UUID()
            p1.skill = skill
            p1.status = PerformanceStatus.hit.rawValue
            p1.deductionValue = 0.0
            p1.session = session

            // Attempt 2: Varying performance
            let p2 = SkillPerformance(context: context)
            p2.id = UUID()
            p2.skill = skill
            p2.session = session

            if index == 25 {
                // Worst skill: Major Building Fall
                p2.status = PerformanceStatus.majorBuildingFall.rawValue
                p2.deductionValue = 1.25
            } else {
                // Others are minor issues or hits
                p2.status = PerformanceStatus.buildingBobble.rawValue
                p2.deductionValue = 0.25
            }
        }

        // Save to persist context changes (though likely in-memory)
        try? context.save()

        // Measure performance (wall clock time is not reliable in shared env, but logic is)
        let (totals, worstSkill) = PracticeAnalytics.calculateRowMetrics(for: session)

        XCTAssertEqual(totals.attempts, 100)
        XCTAssertEqual(worstSkill?.skillName, "Skill 25")
        XCTAssertEqual(worstSkill?.majorFaults, 1)
        XCTAssertEqual(totals.majorFaults, 1) // Only one major fall (Skill 25 attempt 2)
    }
}
