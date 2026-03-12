//
//  ScoreSheetDefaults.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/14/26.
//

import Foundation

enum ScoreSheetDefaults {
    struct Entry: Hashable {
        let category: ScoreCategory
        let maxScore: Double
        let baseSubtraction: Double
    }

    static let competitionEntries: [Entry] = [
        Entry(category: .stuntDifficulty, maxScore: 4.5, baseSubtraction: 2.5),
        Entry(category: .stuntDOD, maxScore: 0.8, baseSubtraction: 0.0),
        Entry(category: .stuntMPD, maxScore: 0.7, baseSubtraction: 0.0),
        Entry(category: .stuntExecution, maxScore: 4.0, baseSubtraction: 2.8),
        Entry(category: .stuntDrivers, maxScore: 1.5, baseSubtraction: 0.0),
        Entry(category: .pyramidDifficulty, maxScore: 4.0, baseSubtraction: 2.0),
        Entry(category: .pyramidExecution, maxScore: 4.0, baseSubtraction: 2.8),
        Entry(category: .tossesDifficulty, maxScore: 2.0, baseSubtraction: 1.0),
        Entry(category: .tossesExecution, maxScore: 2.0, baseSubtraction: 1.3),
        Entry(category: .standingTumblingDifficulty, maxScore: 3.0, baseSubtraction: 1.5),
        Entry(category: .standingTumblingDOD, maxScore: 1.0, baseSubtraction: 0.0),
        Entry(category: .standingTumblingExecution, maxScore: 4.0, baseSubtraction: 2.8),
        Entry(category: .runningTumblingDifficulty, maxScore: 3.0, baseSubtraction: 1.5),
        Entry(category: .runningTumblingDOD, maxScore: 0.5, baseSubtraction: 0.0),
        Entry(category: .runningTumblingMPD, maxScore: 0.5, baseSubtraction: 0.0),
        Entry(category: .runningTumblingExecution, maxScore: 4.0, baseSubtraction: 2.8),
        Entry(category: .jumpsDifficulty, maxScore: 2.0, baseSubtraction: 0.5),
        Entry(category: .jumpsExecution, maxScore: 2.0, baseSubtraction: 1.3),
        Entry(category: .formationsTransitions, maxScore: 2.0, baseSubtraction: 1.0),
        Entry(category: .routineCreativity, maxScore: 2.0, baseSubtraction: 1.5),
        Entry(category: .danceDifficulty, maxScore: 1.0, baseSubtraction: 0.5),
        Entry(category: .danceExecution, maxScore: 1.0, baseSubtraction: 0.5),
        Entry(category: .showmanship, maxScore: 2.0, baseSubtraction: 1.0),
    ]

    static let competitionCategories: [ScoreCategory] = competitionEntries.map { $0.category }

    static let executionOrder: [ScoreCategory] = [
        .stuntExecution,
        .pyramidExecution,
        .tossesExecution,
        .jumpsExecution,
        .standingTumblingExecution,
        .runningTumblingExecution,
    ]

    private static let executionTitles: [ScoreCategory: String] = [
        .stuntExecution: "Stunts",
        .pyramidExecution: "Pyramids",
        .tossesExecution: "Tosses",
        .jumpsExecution: "Jumps",
        .standingTumblingExecution: "Standing Tumble",
        .runningTumblingExecution: "Running Tumble",
    ]

    private static let maxScoreByCategory: [ScoreCategory: Double] = {
        // ⚡ Bolt: Use .lazy.map to avoid intermediate array allocation
        Dictionary(uniqueKeysWithValues: competitionEntries.lazy.map { ($0.category, $0.maxScore) })
    }()

    private static let baseSubtractionByCategory: [ScoreCategory: Double] = {
        // ⚡ Bolt: Use .lazy.map to avoid intermediate array allocation
        Dictionary(uniqueKeysWithValues: competitionEntries.lazy.map { ($0.category, $0.baseSubtraction) })
    }()

    static func maxScore(for category: ScoreCategory) -> Double? {
        maxScoreByCategory[category]
    }

    static func baseSubtraction(for category: ScoreCategory) -> Double {
        baseSubtractionByCategory[category] ?? 0.0
    }

    static func executionTitle(for category: ScoreCategory) -> String {
        executionTitles[category] ?? category.rawValue
    }
}

extension ScoreCategory {
    var defaultMaxScore: Double? {
        ScoreSheetDefaults.maxScore(for: self)
    }

    var baseSubtraction: Double {
        ScoreSheetDefaults.baseSubtraction(for: self)
    }
}
