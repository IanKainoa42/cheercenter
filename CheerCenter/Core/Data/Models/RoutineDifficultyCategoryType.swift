import Foundation

/// Difficulty categories that map to the United score sheet
public enum RoutineDifficultyCategoryType: String, CaseIterable, Codable, Identifiable {
    case stunts
    case pyramid
    case tosses
    case standingTumbling
    case runningTumbling
    case jumps

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .stunts:
            return "Stunts"
        case .pyramid:
            return "Pyramid"
        case .tosses:
            return "Tosses"
        case .standingTumbling:
            return "Standing Tumbling"
        case .runningTumbling:
            return "Running Tumbling"
        case .jumps:
            return "Jumps"
        }
    }

    public var guidance: String {
        switch self {
        case .stunts:
            return "List stunt skills with group counts."
        case .pyramid:
            return "List pyramid skills with group counts."
        case .tosses:
            return "List toss skills with group counts."
        case .standingTumbling:
            return "List standing tumbling skills with participant counts."
        case .runningTumbling:
            return "List running tumbling skills with participant counts."
        case .jumps:
            return "List jump skills with participant counts."
        }
    }
}
