import Foundation

// MARK: - Scoring Constants

/// Constants used throughout the scoring system
public enum ScoringConstants {
    static let maxStandingDifficulty = 3.0
    static let maxRunningDifficulty = 3.0
    static let maxStuntsDifficulty = 4.5
    static let levelAppropriateString = "Level Appropriate"
    static let unknownSection = "Unknown"
    
    // Performance thresholds
    static let lowPerformanceThreshold = 70.0
    static let highPerformanceThreshold = 90.0
    
    // Team size thresholds
    static let smallTeamThreshold = 12
    
    // DoD thresholds
    static let lowDoDThreshold = 0.3
    static let mediumDoDThreshold = 0.5
    static let highDoDThreshold = 0.7
}
