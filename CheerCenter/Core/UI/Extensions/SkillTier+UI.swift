import CheerRulesKit
import SwiftUI

extension SkillTier {
    var displayName: String {
        switch self {
        case .level:
            return "Level Appropriate"
        case .advanced:
            return "Advanced"
        case .elite:
            return "Elite"
        }
    }

    var accentColor: Color {
        switch self {
        case .level:
            return .gray
        case .advanced:
            return .teal
        case .elite:
            return .pink
        }
    }
}
