import Foundation

// MARK: - Core Scoring Models

/// Represents scoring guidance and recommendations for coaches
public struct ScoringGuidance: Identifiable, Sendable {
    public let id = UUID()
    public let category: String
    public let message: String
    public let priority: Priority

    public enum Priority: String, CaseIterable, Sendable {
        case high = "High"
        case medium = "Medium"
        case low = "Low"
    }

    public init(category: String, message: String, priority: Priority) {
        self.category = category
        self.message = message
        self.priority = priority
    }
}

/// Represents the difficulty and degree of difficulty for a specific category
/// Represents the difficulty and degree of difficulty for a specific category
public struct CategoryScore: Sendable {
    public let difficulty: Double
    public let degreeOfDifficulty: Double
    public let maxParticipationBonus: Double
    public let maxDifficulty: Double
    public let maxDegreeOfDifficulty: Double
    public let maxParticipationBonusPossible: Double

    public init(
        difficulty: Double,
        degreeOfDifficulty: Double,
        maxParticipationBonus: Double = 0.0,
        maxDifficulty: Double,
        maxDegreeOfDifficulty: Double,
        maxParticipationBonusPossible: Double = 0.0
    ) {
        self.difficulty = difficulty
        self.degreeOfDifficulty = degreeOfDifficulty
        self.maxParticipationBonus = maxParticipationBonus
        self.maxDifficulty = maxDifficulty
        self.maxDegreeOfDifficulty = maxDegreeOfDifficulty
        self.maxParticipationBonusPossible = maxParticipationBonusPossible
    }

    public var total: Double { difficulty + degreeOfDifficulty + maxParticipationBonus }
    public var maxTotal: Double {
        maxDifficulty + maxDegreeOfDifficulty + maxParticipationBonusPossible
    }
    public var percentage: Double { maxTotal > 0 ? (total / maxTotal) * 100 : 0 }

    // Performance analysis properties
    public var isMaximized: Bool { percentage >= 95.0 }
    public var needsImprovement: Bool { percentage < 70.0 }

    public var status: String {
        if isMaximized {
            return "Maximized"
        } else if needsImprovement {
            return "Needs Improvement"
        } else {
            return "Good"
        }
    }
}

/// Represents the complete scoring breakdown for a routine
public struct RoutineScore: Sendable {
    public let standingTumbling: CategoryScore
    public let runningTumbling: CategoryScore
    public let stunts: CategoryScore
    public let tosses: CategoryScore
    public let jumps: CategoryScore
    public let pyramid: CategoryScore

    public init(
        standingTumbling: CategoryScore,
        runningTumbling: CategoryScore,
        stunts: CategoryScore,
        tosses: CategoryScore,
        jumps: CategoryScore,
        pyramid: CategoryScore
    ) {
        self.standingTumbling = standingTumbling
        self.runningTumbling = runningTumbling
        self.stunts = stunts
        self.tosses = tosses
        self.jumps = jumps
        self.pyramid = pyramid
    }

    public var totalScore: Double {
        standingTumbling.total + runningTumbling.total + stunts.total + tosses.total + jumps.total
            + pyramid.total
    }

    public var maxPossibleScore: Double {
        standingTumbling.maxTotal + runningTumbling.maxTotal + stunts.maxTotal + tosses.maxTotal
            + jumps.maxTotal + pyramid.maxTotal
    }

    public var overallPercentage: Double {
        maxPossibleScore > 0 ? (totalScore / maxPossibleScore) * 100 : 0
    }
}
