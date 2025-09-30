//
//  AppColors.swift
//  CheerCenter
//
//  Created by Ian Richardson on 9/5/25.
//

import SwiftUI

// MARK: - App Color System

/// Centralized color utilities for consistent theming across the app
/// Provides semantic color names and brand colors for easy maintenance
struct AppColors {
    
    // MARK: - Brand Colors
    
    /// Primary brand color - used for main actions and highlights
    static let primary = Color("PrimaryColor")
    
    static let secondary = named("SecondaryColor", fallback: .gray)
    
    static let accent = named("AccentColor", fallback: .purple)
    
    // MARK: - Semantic Colors
    
    /// Success color - used for positive feedback
    static let success = Color.green
    
    /// Warning color - used for cautionary messages
    static let warning = Color.orange
    
    /// Error color - used for error states
    static let error = Color.red
    
    /// Info color - used for informational messages
    static let info = Color.blue
    
    // MARK: - Background Colors
    
    static let background = named("BackgroundColor", fallback: Color(.systemBackground))
    
    static let secondaryBackground = named("SecondaryBackgroundColor", fallback: Color(.secondarySystemBackground))
    
    static let tertiaryBackground = named("TertiaryBackgroundColor", fallback: Color(.tertiarySystemBackground))
    
    static let cardBackground = named("CardBackgroundColor", fallback: Color(.systemBackground))
    
    // MARK: - Text Colors
    
    static let text = named("TextColor", fallback: Color(.label))
    
    static let secondaryText = named("SecondaryTextColor", fallback: Color(.secondaryLabel))
    
    static let tertiaryText = named("TertiaryTextColor", fallback: Color(.tertiaryLabel))
    
    static let placeholderText = named("PlaceholderTextColor", fallback: Color(.placeholderText))
    
    // MARK: - Border Colors
    
    static let border = named("BorderColor", fallback: Color(.separator))
    
    static let secondaryBorder = named("SecondaryBorderColor", fallback: Color(.opaqueSeparator))
    
    // MARK: - Status Colors
    
    /// Active status color
    static let active = Color.green
    
    /// Inactive status color
    static let inactive = Color.gray
    
    /// Pending status color
    static let pending = Color.orange
    
    /// Completed status color
    static let completed = Color.blue
    
    // MARK: - Skill Level Colors
    
    /// Level 1 color
    static let level1 = Color.blue
    
    /// Level 2 color
    static let level2 = Color.green
    
    /// Level 3 color
    static let level3 = Color.orange
    
    /// Level 4 color
    static let level4 = Color.red
    
    /// Level 5 color
    static let level5 = Color.purple
    
    /// Level 6 color
    static let level6 = Color.pink
    
    /// Level 7 color
    static let level7 = Color.indigo
    
    // MARK: - Section Colors
    
    /// Opening section color
    static let opening = Color.blue
    
    /// Stunt section color
    static let stunt = Color.green
    
    /// Tumbling section color
    static let tumbling = Color.orange
    
    /// Jump section color
    static let jump = Color.purple
    
    /// Pyramid section color
    static let pyramid = Color.red
    
    /// Toss section color
    static let toss = Color.pink
    
    /// Closing section color
    static let closing = Color.indigo
    
    // MARK: - Performance Colors
    
    /// Hit performance color
    static let hit = Color.green
    
    /// Miss performance color
    static let miss = Color.red
    
    /// Partial hit performance color
    static let partialHit = Color.orange
    
    /// Not attempted performance color
    static let notAttempted = Color.gray
    
    // MARK: - Difficulty Colors
    
    /// Easy difficulty color
    static let easy = Color.green
    
    /// Medium difficulty color
    static let medium = Color.orange
    
    /// Hard difficulty color
    static let hard = Color.red
    
    /// Expert difficulty color
    static let expert = Color.purple
    
    // MARK: - Team Status Colors
    
    /// Team active color
    static let teamActive = Color.green
    
    /// Team inactive color
    static let teamInactive = Color.gray
    
    /// Team pending color
    static let teamPending = Color.orange
    
    // MARK: - Routine Status Colors
    
    /// Routine complete color
    static let routineComplete = Color.green
    
    /// Routine incomplete color
    static let routineIncomplete = Color.orange
    
    /// Routine empty color
    static let routineEmpty = Color.red
    
    // MARK: - Practice Session Colors
    
    /// Practice session completed color
    static let sessionCompleted = Color.green
    
    /// Practice session in progress color
    static let sessionInProgress = Color.blue
    
    /// Practice session scheduled color
    static let sessionScheduled = Color.orange
    
    /// Practice session cancelled color
    static let sessionCancelled = Color.red
    
    // MARK: - Analytics Colors
    
    /// Performance trend up color
    static let trendUp = Color.green
    
    /// Performance trend down color
    static let trendDown = Color.red
    
    /// Performance trend stable color
    static let trendStable = Color.blue
    
    /// Performance trend unknown color
    static let trendUnknown = Color.gray
    
    // MARK: - Chart Colors
    
    /// Chart color 1
    static let chart1 = Color.blue
    
    /// Chart color 2
    static let chart2 = Color.green
    
    /// Chart color 3
    static let chart3 = Color.orange
    
    /// Chart color 4
    static let chart4 = Color.red
    
    /// Chart color 5
    static let chart5 = Color.purple
    
    /// Chart color 6
    static let chart6 = Color.pink
    
    /// Chart color 7
    static let chart7 = Color.indigo
    
    /// Chart color 8
    static let chart8 = Color.teal
    
    // MARK: - Accessibility Colors
    
    /// High contrast text color
    static let highContrastText = Color(.label)
    
    /// High contrast background color
    static let highContrastBackground = Color(.systemBackground)
    
    /// High contrast border color
    static let highContrastBorder = Color(.label)
    
    // MARK: - Dark Mode Colors
    
    static let darkPrimary = named("DarkPrimaryColor", fallback: .blue)
    
    static let darkSecondary = named("DarkSecondaryColor", fallback: .gray)
    
    static let darkAccent = named("DarkAccentColor", fallback: .purple)
    
    static let darkBackground = named("DarkBackgroundColor", fallback: Color(.systemBackground))
    
    static let darkText = named("DarkTextColor", fallback: Color(.label))
    
    // MARK: - Helper Methods
    
    /// Returns a Color from the asset catalog with a fallback if the asset is missing
    /// - Parameters:
    ///   - name: The asset name
    ///   - fallback: The fallback Color to use if the asset cannot be found
    /// - Returns: A SwiftUI Color, using the asset if available or the fallback otherwise
    static func named(_ name: String, fallback: Color) -> Color {
        if let uiColor = UIColor(named: name) {
            return Color(uiColor)
        } else {
            return fallback
        }
    }
    
    /// Get color for a specific skill level
    /// - Parameter level: The skill level (1-7)
    /// - Returns: The appropriate color for the level
    static func color(for level: Int) -> Color {
        switch level {
        case 1: return level1
        case 2: return level2
        case 3: return level3
        case 4: return level4
        case 5: return level5
        case 6: return level6
        case 7: return level7
        default: return primary
        }
    }
    
    /// Get color for a specific section
    /// - Parameter section: The section name
    /// - Returns: The appropriate color for the section
    static func color(for section: String) -> Color {
        switch section.lowercased() {
        case "opening": return opening
        case "stunt", "stunts": return stunt
        case "tumbling": return tumbling
        case "jump", "jumps": return jump
        case "pyramid": return pyramid
        case "toss", "tosses": return toss
        case "closing": return closing
        default: return primary
        }
    }
    
    /// Get color for a specific performance
    /// - Parameter performance: The performance type
    /// - Returns: The appropriate color for the performance
    static func performanceColor(for performance: String) -> Color {
        switch performance.lowercased() {
        case "hit": return hit
        case "miss": return miss
        case "partial", "partial hit": return partialHit
        case "not attempted", "not_attempted": return notAttempted
        default: return primary
        }
    }
    
    /// Get color for a specific difficulty
    /// - Parameter difficulty: The difficulty level
    /// - Returns: The appropriate color for the difficulty
    static func difficultyColor(for difficulty: String) -> Color {
        switch difficulty.lowercased() {
        case "easy": return easy
        case "medium": return medium
        case "hard": return hard
        case "expert": return expert
        default: return primary
        }
    }
    
    /// Get color for a specific team status
    /// - Parameter status: The team status
    /// - Returns: The appropriate color for the status
    static func teamStatusColor(for status: String) -> Color {
        switch status.lowercased() {
        case "active": return teamActive
        case "inactive": return teamInactive
        case "pending": return teamPending
        default: return primary
        }
    }
    
    /// Get color for a specific routine status
    /// - Parameter status: The routine status
    /// - Returns: The appropriate color for the status
    static func routineStatusColor(for status: String) -> Color {
        switch status.lowercased() {
        case "complete", "completed": return routineComplete
        case "incomplete": return routineIncomplete
        case "empty": return routineEmpty
        default: return primary
        }
    }
    
    /// Get color for a specific practice session status
    /// - Parameter status: The practice session status
    /// - Returns: The appropriate color for the status
    static func sessionStatusColor(for status: String) -> Color {
        switch status.lowercased() {
        case "completed": return sessionCompleted
        case "in progress", "in_progress": return sessionInProgress
        case "scheduled": return sessionScheduled
        case "cancelled", "canceled": return sessionCancelled
        default: return primary
        }
    }
    
    /// Get color for a specific analytics trend
    /// - Parameter trend: The trend direction
    /// - Returns: The appropriate color for the trend
    static func trendColor(for trend: String) -> Color {
        switch trend.lowercased() {
        case "up", "increasing": return trendUp
        case "down", "decreasing": return trendDown
        case "stable", "unchanged": return trendStable
        case "unknown": return trendUnknown
        default: return primary
        }
    }
    
    /// Get chart color for a specific index
    /// - Parameter index: The chart color index
    /// - Returns: The appropriate chart color
    static func chartColor(for index: Int) -> Color {
        switch index % 8 {
        case 0: return chart1
        case 1: return chart2
        case 2: return chart3
        case 3: return chart4
        case 4: return chart5
        case 5: return chart6
        case 6: return chart7
        case 7: return chart8
        default: return chart1
        }
    }
    
    /// Get adaptive color that changes based on appearance
    /// - Parameters:
    ///   - light: The color to use in light mode
    ///   - dark: The color to use in dark mode
    /// - Returns: The adaptive color
    static func adaptive(light: Color, dark: Color) -> Color {
        return Color(UIColor { traitCollection in
            switch traitCollection.userInterfaceStyle {
            case .dark:
                return UIColor(dark)
            case .light, .unspecified:
                return UIColor(light)
            @unknown default:
                return UIColor(light)
            }
        })
    }
    
    /// Get color with opacity
    /// - Parameters:
    ///   - color: The base color
    ///   - opacity: The opacity (0.0 to 1.0)
    /// - Returns: The color with opacity applied
    static func withOpacity(_ color: Color, _ opacity: Double) -> Color {
        return color.opacity(opacity)
    }
    
    /// Get color with brightness adjustment
    /// - Parameters:
    ///   - color: The base color
    ///   - brightness: The brightness adjustment (-1.0 to 1.0)
    /// - Returns: The color with brightness applied
    static func withBrightness(_ color: Color, _ brightness: Double) -> Color {
        return Color(UIColor(color).withBrightness(brightness))
    }
    
    /// Get color with saturation adjustment
    /// - Parameters:
    ///   - color: The base color
    ///   - saturation: The saturation adjustment (-1.0 to 1.0)
    /// - Returns: The color with saturation applied
    static func withSaturation(_ color: Color, _ saturation: Double) -> Color {
        return Color(UIColor(color).withSaturation(saturation))
    }
}

// MARK: - UIColor Extensions

extension UIColor {
    /// Create a color with brightness adjustment
    /// - Parameter brightness: The brightness adjustment (-1.0 to 1.0)
    /// - Returns: The color with brightness applied
    func withBrightness(_ brightness: Double) -> UIColor {
        var hue: CGFloat = 0
        var saturation: CGFloat = 0
        var currentBrightness: CGFloat = 0
        var alpha: CGFloat = 0
        
        getHue(&hue, saturation: &saturation, brightness: &currentBrightness, alpha: &alpha)
        
        let newBrightness = max(0, min(1, currentBrightness + CGFloat(brightness)))
        
        return UIColor(hue: hue, saturation: saturation, brightness: newBrightness, alpha: alpha)
    }
    
    /// Create a color with saturation adjustment
    /// - Parameter saturation: The saturation adjustment (-1.0 to 1.0)
    /// - Returns: The color with saturation applied
    func withSaturation(_ saturation: Double) -> UIColor {
        var hue: CGFloat = 0
        var currentSaturation: CGFloat = 0
        var brightness: CGFloat = 0
        var alpha: CGFloat = 0
        
        getHue(&hue, saturation: &currentSaturation, brightness: &brightness, alpha: &alpha)
        
        let newSaturation = max(0, min(1, currentSaturation + CGFloat(saturation)))
        
        return UIColor(hue: hue, saturation: newSaturation, brightness: brightness, alpha: alpha)
    }
}

// MARK: - Color Extensions

extension Color {
    /// Create a color from hex string
    /// - Parameter hex: The hex color string (e.g., "#FF0000" or "FF0000")
    /// - Returns: The color from hex string
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }
        
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
    
    /// Convert color to hex string
    /// - Returns: The hex string representation of the color
    func toHex() -> String {
        let uiColor = UIColor(self)
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        
        uiColor.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        
        let rgb: Int = (Int)(red * 255) << 16 | (Int)(green * 255) << 8 | (Int)(blue * 255) << 0
        
        return String(format: "#%06x", rgb)
    }
}

