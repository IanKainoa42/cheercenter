//
//  AppConfiguration.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import Foundation
import SwiftUI
import UIKit

/// Centralized configuration for app-wide settings, colors, and thresholds
/// This allows designers and developers to adjust values without code changes
struct AppConfiguration {
    // MARK: - Routine Status Configuration
    
    /// Configuration for routine status colors and thresholds
    struct RoutineStatus {
        /// Minimum skill count to be considered "good" (green)
        static let goodThreshold: Int = 20
        
        /// Minimum skill count to be considered "fair" (orange)
        static let fairThreshold: Int = 10
        
        /// Color for routines with no skills assigned
        static let emptyColor: Color = .gray
        
        /// Color for routines with good skill count (>= goodThreshold)
        static let goodColor: Color = .green
        
        /// Color for routines with fair skill count (>= fairThreshold)
        static let fairColor: Color = .orange
        
        /// Color for routines with poor skill count (< fairThreshold)
        static let poorColor: Color = .red
        
        /// Get the appropriate color for a given skill count
        /// - Parameter skillCount: Number of skills assigned to the routine
        /// - Returns: Color representing the routine's status
        static func color(for skillCount: Int) -> Color {
            if skillCount == 0 {
                return emptyColor
            } else if skillCount >= goodThreshold {
                return goodColor
            } else if skillCount >= fairThreshold {
                return fairColor
            } else {
                return poorColor
            }
        }
    }
    
    // MARK: - Performance Status Configuration
    
    /// Configuration for performance-related colors and thresholds
    struct Performance {
        /// Color for perfect performance (no deductions)
        static let perfectColor: Color = BrandTheme.ColorToken.success

        /// Color for performance with deductions
        static let deductionColor: Color = BrandTheme.ColorToken.rust

        /// Color for performance with issues but not major faults
        static let issueColor: Color = BrandTheme.ColorToken.gold

        /// Color for major faults
        static let majorFaultColor: Color = BrandTheme.ColorToken.rust

        /// Color for clean hits
        static let hitColor: Color = BrandTheme.ColorToken.success

        /// Color for problematic skills
        static let problematicSkillColor: Color = BrandTheme.ColorToken.gold
        
        /// Get color for total deduction amount
        /// - Parameter deduction: Total deduction value
        /// - Returns: Color representing the deduction level
        static func color(forDeduction deduction: Double) -> Color {
            deduction > 0 ? deductionColor : perfectColor
        }
        
        /// Get color for major faults count
        /// - Parameter majorFaults: Number of major faults
        /// - Returns: Color representing the fault level
        static func color(forMajorFaults majorFaults: Int) -> Color {
            majorFaults > 0 ? majorFaultColor : perfectColor
        }
        
        /// Get color for hit rate
        /// - Parameter hitRate: Hit rate as a decimal (0.0 to 1.0)
        /// - Returns: Color representing the hit rate level
        static func color(forHitRate hitRate: Double) -> Color {
            hitRate < 1.0 ? issueColor : perfectColor
        }

        /// Traffic-light hit rate for dashboards and charts (success / gold / rust).
        static func tierColor(forHitRate hitRate: Double) -> Color {
            if hitRate >= 0.9 { return perfectColor }
            if hitRate >= 0.75 { return issueColor }
            return deductionColor
        }
    }
    
    // MARK: - Difficulty Configuration
    
    /// Configuration for skill difficulty colors
    struct Difficulty {
        /// Color for level appropriate skills
        static let levelAppropriateColor: Color = .green
        
        /// Color for advanced level appropriate skills
        static let advancedColor: Color = .orange
        
        /// Color for elite level appropriate skills
        static let eliteColor: Color = .red
        
        /// Color for unknown difficulty
        static let unknownColor: Color = .gray
        
        /// Get color for skill difficulty
        /// - Parameter difficulty: Difficulty level string
        /// - Returns: Color representing the difficulty level
        static func color(for difficulty: String) -> Color {
            switch difficulty {
            case "Level Appropriate":
                return levelAppropriateColor
            case "Advanced Level Appropriate":
                return advancedColor
            case "Elite Level Appropriate":
                return eliteColor
            default:
                return unknownColor
            }
        }
    }
    
    // MARK: - Cache Configuration
    
    /// Configuration for cache settings
    struct Cache {
        /// Duration in seconds for which cached data remains valid
        static let validityDuration: TimeInterval = 300 // 5 minutes
        
        /// Maximum number of cached items to keep in memory
        static let maxCacheSize: Int = 100
    }
    
    // MARK: - Scoring Configuration
    
    /// Configuration for scoring-related settings
    struct Scoring {
        /// Minimum number of skills required in a routine
        static let minimumSkillsRequired = 5
        
        /// Level threshold for elite skills
        static let eliteLevelThreshold = 5
        
        /// Jump skill keywords for classification
        static let jumpSkillKeywords = ["JUMP", "TOE TOUCH", "PIKE", "HURDLER", "FRONT", "SIDE", "SWITCH", "DOUBLE", "TRIPLE"]
        
        /// Required categories for routine compliance
        static let requiredCategories = ["Standing Tumbling", "Running Tumbling", "Stunts", "Jumps"]
    }
    
    // MARK: - UI Configuration
    
    /// Configuration for UI-related settings
    struct UI {
        /// Default animation duration for transitions
        static let defaultAnimationDuration: Double = 0.3
        
        /// Corner radius for cards and rounded rectangles
        static let cardCornerRadius: CGFloat = mediumCornerRadius
        
        /// Padding for card content
        static let cardPadding: CGFloat = 16
        
        /// Large corner radius for prominent cards
        static let largeCardCornerRadius: CGFloat = largeCornerRadius

        /// Spacing between elements in lists
        static let listSpacing: CGFloat = 8
        
        // MARK: - Additional UI Constants
        
        /// Small corner radius for compact elements
        static let smallCornerRadius: CGFloat = 8
        
        /// Medium corner radius for standard elements
        static let mediumCornerRadius: CGFloat = 12

        /// Large corner radius for prominent elements
        static let largeCornerRadius: CGFloat = 16

        /// Button padding
        static let buttonPadding: CGFloat = 24
        
        /// Small padding
        static let smallPadding: CGFloat = 8
        
        /// Medium padding
        static let mediumPadding: CGFloat = 16
        
        /// Large padding
        static let largePadding: CGFloat = 24
        
        /// Progress view scale
        static let progressViewScale: CGFloat = 1.2

        /// Shadow configuration
        struct Shadow {
            static let color = Color.primary.opacity(0.1)

            // Standard shadow
            static let radius: CGFloat = 4
            static let x: CGFloat = 0
            static let y: CGFloat = 2

            // Large shadow (for prominent cards)
            static let largeRadius: CGFloat = 8
            static let largeX: CGFloat = 0
            static let largeY: CGFloat = 4
        }
    }
    
    // MARK: - App Constants
    
    /// Centralized constants for the CheerCenter application
    struct Constants {
        // MARK: - Quantity Limits
        
        struct QuantityLimits {
            static let minQuantity = 1
            static let maxQuantity = 50
        }
        
        // MARK: - Default Team Level
        
        struct DefaultTeamLevel {
            static let level1 = 1
        }
        
        // MARK: - Default Categories
        
        struct DefaultCategories {
            static let all = "All"
            static let categories = [
                "All",
                "Stunts - Release Style",
                "Stunts - Inversion Style",
                "Stunts - Twisting",
                "Stunts - Combinations/Other",
                "Stunts - Dismount",
                "Standing Tumbling",
                "Running Tumbling",
                "Tosses",
            ]
            
            /// Mapping from section names to category names for skill editing
            static let categoryMapping: [String: String] = [
                "running tumbling": "Running Tumbling",
                "standing tumbling": "Standing Tumbling",
                "stunt": "Stunts - Combinations/Other",
                "toss": "Tosses",
            ]
        }
        
        // MARK: - Animation Durations
        
        struct AnimationDurations {
            static let short = 0.1
            static let medium = 0.3
            static let long = 0.5
        }
        
        // MARK: - Stunt Positions
        
        struct StuntPositions {
            static let names = [
                NSLocalizedString("Flyer", comment: "Stunt position name"),
                NSLocalizedString("Spotter", comment: "Stunt position name"),
                NSLocalizedString("Main Base", comment: "Stunt position name"),
                NSLocalizedString("Side Base", comment: "Stunt position name"),
                NSLocalizedString("Front Spot", comment: "Stunt position name"),
            ]
        }
    }
    
    // MARK: - Core Data Configuration
    
    /// Configuration for Core Data fetch requests
    struct CoreData {
        /// Default value for returnsObjectsAsFaults in fetch requests
        /// Set to false for better performance (objects are fully loaded)
        static let returnsObjectsAsFaults: Bool = false
    }
    
    // MARK: - Debug Configuration
    
    #if DEBUG
    /// Debug-only configuration settings
    struct Debug {
        /// Enable verbose logging
        static let verboseLogging: Bool = false
        
        /// Enable performance monitoring
        static let performanceMonitoring: Bool = true
        
        /// Enable Core Data debugging
        static let coreDataDebugging: Bool = false

        /// Gate developer-only UI (set CHEERCENTER_DEBUG_MENU=1 in the scheme env)
        static var isDebugMenuEnabled: Bool {
            ProcessInfo.processInfo.environment["CHEERCENTER_DEBUG_MENU"] == "1"
        }
    }
    #endif
    
    // MARK: - Color System
    
    /// Centralized color utilities for consistent theming across the app
    /// Provides semantic color names and brand colors for easy maintenance
    struct Colors {
        // MARK: - Brand Colors
        
        /// Primary brand color - Deep Crimson CTAs and selection
        static let primary = named("PrimaryColor", fallback: BrandTheme.ColorToken.deepCrimson)

        /// Secondary brand color - muted captions and chrome
        static let secondary = named("SecondaryColor", fallback: BrandTheme.ColorToken.mute)

        /// Accent brand color — same as primary; only one brand accent
        static let accent = named("AccentColor", fallback: BrandTheme.ColorToken.deepCrimson)

        // MARK: - Semantic Colors

        /// Success color - used for positive feedback
        static let success = named("SuccessColor", fallback: BrandTheme.ColorToken.success)

        /// Warning color - used for cautionary messages
        static let warning = named("WarningColor", fallback: BrandTheme.ColorToken.gold)

        /// Error color - used for error states (functional rust, not brand crimson)
        static let error = named("ErrorColor", fallback: BrandTheme.ColorToken.rust)

        /// Info color - ink for neutral informational chrome
        static let info = named("InkColor", fallback: BrandTheme.ColorToken.ink)

        /// Gold color - used for premium highlights (e.g., MVP)
        static let gold = named("GoldColor", fallback: BrandTheme.ColorToken.gold)

        // MARK: - Background Colors

        /// Primary background color — Paper field
        static let background = named("BackgroundColor", fallback: BrandTheme.ColorToken.paper)

        /// Secondary background color
        static let secondaryBackground = named(
            "SecondaryBackgroundColor", fallback: Color(brandHex: 0xECEAE6))

        /// Tertiary background color
        static let tertiaryBackground = named(
            "TertiaryBackgroundColor", fallback: Color(brandHex: 0xE2E0DC))

        /// Card background color
        static let cardBackground = named("CardBackgroundColor", fallback: .white)

        // MARK: - Text Colors

        /// Primary text color
        static let text = named("TextColor", fallback: BrandTheme.ColorToken.ink)

        /// Secondary text color
        static let secondaryText = named("SecondaryTextColor", fallback: BrandTheme.ColorToken.mute)

        /// Tertiary text color
        static let tertiaryText = named("TertiaryTextColor", fallback: BrandTheme.ColorToken.mute)

        /// Placeholder text color
        static let placeholderText = named("PlaceholderTextColor", fallback: BrandTheme.ColorToken.muteOnGraphite)

        // MARK: - Border Colors

        /// Primary border color
        static let border = named("BorderColor", fallback: Color(brandHex: 0xD8D6D2))

        /// Secondary border color
        static let secondaryBorder = named("SecondaryBorderColor", fallback: Color(brandHex: 0xC8C6C2))
        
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
    }
}
