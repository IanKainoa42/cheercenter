//
//  ScoreboardEvaluatorTests.swift
//  CheerCenterTests
//

import CheerRulesKit
import XCTest
@testable import CheerCenter

final class ScoreboardEvaluatorTests: XCTestCase {
    func test_GivenLevel1Team_WhenEvaluating_ThenTossesExcludedFromCategoriesAndMax() {
        let team = ScoreboardTeam(
            name: "Mini 1",
            level: 1,
            athleteCount: 16,
            skills: [],
            jumpBlock: JumpBlockConfiguration()
        )

        let eval = ScoreboardEvaluator.evaluate(team: team)

        XCTAssertFalse(eval.categories.contains(where: { $0.category == .tosses }))
        XCTAssertEqual(eval.maxPossibleScore, 20.0, accuracy: 0.01)
    }

    func test_GivenSampleLevel4Team_WhenEvaluating_ThenProducesScoreAndActionableUpgrades() {
        let sample = ScoreboardTeam.sampleLevel4()
        let eval = ScoreboardEvaluator.evaluate(team: sample)

        XCTAssertGreaterThan(eval.totalScore, 14.0)
        XCTAssertLessThan(eval.totalScore, eval.maxPossibleScore)
        XCTAssertGreaterThan(eval.pointsLeftOnTable, 0.5)
        XCTAssertFalse(eval.upgrades.isEmpty)
        // Jumps sample has 3 identical Toe Touches -> should suggest variety for +0.5
        XCTAssertEqual(eval.category(.jumps)?.score.total ?? 0, 1.5, accuracy: 0.01)
        XCTAssertEqual(eval.category(.jumps)?.topUpgrade?.potentialGain ?? 0, 0.5, accuracy: 0.01)
    }

    func test_GivenTeam_WhenSimulatingAthleteDrop_ThenThresholdsUpdate() {
        let sample = ScoreboardTeam.sampleLevel4() // 19 athletes -> 18..22 bracket (bldg MOST=4, tumb MOST=10)
        let baseline = ScoreboardEvaluator.evaluate(team: sample)
        let dropped = ScoreboardEvaluator.evaluate(team: sample, simulatedSize: 17) // 12..17 bracket (bldg MOST=3, tumb MOST=7)

        XCTAssertEqual(baseline.thresholds.buildingMost, 4)
        XCTAssertEqual(dropped.thresholds.buildingMost, 3)
        XCTAssertEqual(baseline.thresholds.tumblingMost, 10)
        XCTAssertEqual(dropped.thresholds.tumblingMost, 7)
    }
}
