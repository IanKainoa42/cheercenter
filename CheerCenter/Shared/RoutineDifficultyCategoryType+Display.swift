import SwiftUI

extension RoutineDifficultyCategoryType {
    var iconName: String {
        switch self {
        case .stunts:
            return "figure.2.and.child.holdinghands"
        case .pyramid:
            return "triangle"
        case .tosses:
            return "arrow.triangle.2.circlepath.camera"
        case .standingTumbling:
            return "figure.stand.line.dotted.figure.stand"
        case .runningTumbling:
            return "hare.fill"
        case .jumps:
            return "arrow.up.right"
        }
    }
    
    var accentColor: Color {
        switch self {
        case .stunts:
            return .purple
        case .pyramid:
            return .pink
        case .tosses:
            return .orange
        case .standingTumbling:
            return .blue
        case .runningTumbling:
            return .teal
        case .jumps:
            return .cyan
        }
    }
    
    /// Short label for inline pickers.
    var unitsLabel: String {
        switch self {
        case .stunts, .tosses, .pyramid:
            return "Groups"
        case .standingTumbling, .runningTumbling, .jumps:
            return "Quantity"
        }
    }
    
    /// Descriptive label used in summaries to reinforce United score sheet language.
    var descriptiveUnitsLabel: String {
        switch self {
        case .stunts, .tosses, .pyramid:
            return "Groups"
        case .standingTumbling, .runningTumbling, .jumps:
            return "Athletes"
        }
    }
}
