import Foundation

/// Defines rules for how participation is counted for different scoring categories
public enum ScoringParticipationRule {
    case athletes
    case groups
}

/// Centralized source of truth for scoring participation rules
public struct ScoringParticipationRules {

    /// Determines the counting rule for a given category type
    /// - Parameter categoryType: The difficulty category type
    /// - Returns: The rule to apply (count athletes or count groups)
    public static func rule(for categoryType: RoutineDifficultyCategoryType)
        -> ScoringParticipationRule
    {
        switch categoryType {
        case .stunts, .tosses, .pyramid:
            return .groups
        case .standingTumbling, .runningTumbling, .jumps:
            return .athletes
        }
    }

    /// Determines the minimum required entries for a category type
    /// - Parameter categoryType: The difficulty category type
    /// - Returns: The minimum number of entries (e.g. 4 for stunts, 2 for tumbling)
    public static func minEntries(for categoryType: RoutineDifficultyCategoryType) -> Int {
        switch categoryType {
        case .stunts, .pyramid:
            return 4
        case .tosses, .standingTumbling, .runningTumbling, .jumps:
            return 2
        }
    }
}
