import SwiftUI

/// Shared utility for determining difficulty color across the app.
/// Provides consistent color coding for skill difficulty levels.
public struct DifficultyColorHelper {
    /// Returns the appropriate color for a given difficulty string.
    ///
    /// - Parameter difficulty: The difficulty string (e.g., "Level Appropriate", "Advanced Level Appropriate")
    /// - Returns: A SwiftUI Color representing the difficulty level
    public static func color(for difficulty: String) -> Color {
        switch difficulty {
        case SkillConstants.Difficulty.levelAppropriate:
            return .green
        case SkillConstants.Difficulty.advanced:
            return .orange
        case SkillConstants.Difficulty.elite:
            return .red
        default:
            return .gray
        }
    }

    /// Returns the appropriate color for an OfficialSkill's difficulty.
    ///
    /// - Parameter skill: The OfficialSkill to get the difficulty color for
    /// - Returns: A SwiftUI Color representing the skill's difficulty level
    public static func color(for skill: OfficialSkill) -> Color {
        return color(for: skill.difficulty)
    }
}
