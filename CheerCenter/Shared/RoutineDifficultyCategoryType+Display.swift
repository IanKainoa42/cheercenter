import SwiftUI

extension RoutineDifficultyCategoryType {
    /// Brand asset for checklist / scoresheet section headers.
    var brandIcon: BrandIcon {
        switch self {
        case .stunts, .pyramid:
            return .stuntGroups
        case .tosses:
            return .skills
        case .standingTumbling, .runningTumbling:
            return .difficulty
        case .jumps:
            return .play
        }
    }

    /// Ink tint for category UI (replaces rainbow `accentColor` in chrome).
    var brandTint: Color { BrandIconColor.token }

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
            return .red
        case .pyramid:
            return .orange
        case .tosses:
            return .yellow
        case .standingTumbling:
            return .purple
        case .runningTumbling:
            return .blue
        case .jumps:
            return .green
        }
    }

    /// Short label for inline pickers.
    var unitsLabel: String {
        switch self {
        case .stunts, .pyramid, .tosses:
            return "Groups"
        case .standingTumbling, .runningTumbling, .jumps:
            return "Athletes"
        }
    }

    /// Descriptive label used in summaries to reinforce United score sheet language.
    var descriptiveUnitsLabel: String {
        "Athletes"
    }
}
