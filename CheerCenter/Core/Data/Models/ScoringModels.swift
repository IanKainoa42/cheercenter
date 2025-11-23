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
public struct CategoryScore: Sendable {
    let difficulty: Double
    let degreeOfDifficulty: Double
    let maxDifficulty: Double
    let maxDegreeOfDifficulty: Double
    
    var total: Double { difficulty + degreeOfDifficulty }
    var maxTotal: Double { maxDifficulty + maxDegreeOfDifficulty }
    var percentage: Double { maxTotal > 0 ? (total / maxTotal) * 100 : 0 }
    
    // Performance analysis properties
    var isMaximized: Bool { percentage >= 95.0 }
    var needsImprovement: Bool { percentage < 70.0 }
    
    var status: String {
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
    let standingTumbling: CategoryScore
    let runningTumbling: CategoryScore
    let stunts: CategoryScore
    let tosses: CategoryScore
    let jumps: CategoryScore
    let pyramid: CategoryScore
    
    var totalScore: Double {
        standingTumbling.total + runningTumbling.total + stunts.total + tosses.total + jumps.total + pyramid.total
    }
    
    var maxPossibleScore: Double {
        standingTumbling.maxTotal + runningTumbling.maxTotal + stunts.maxTotal + tosses.maxTotal + jumps.maxTotal + pyramid.maxTotal
    }
    
    var overallPercentage: Double {
        maxPossibleScore > 0 ? (totalScore / maxPossibleScore) * 100 : 0
    }
}
