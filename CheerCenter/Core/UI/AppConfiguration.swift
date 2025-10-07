//
//  AppConfiguration.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import Foundation
import SwiftUI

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
        static let perfectColor: Color = .green
        
        /// Color for performance with deductions
        static let deductionColor: Color = .red
        
        /// Color for performance with issues but not major faults
        static let issueColor: Color = .orange
        
        /// Color for major faults
        static let majorFaultColor: Color = .red
        
        /// Color for clean hits
        static let hitColor: Color = .green
        
        /// Color for problematic skills
        static let problematicSkillColor: Color = .orange
        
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
    
    // MARK: - UI Configuration
    
    /// Configuration for UI-related settings
    struct UI {
        /// Default animation duration for transitions
        static let defaultAnimationDuration: Double = 0.3
        
        /// Corner radius for cards and rounded rectangles
        static let cardCornerRadius: CGFloat = 12
        
        /// Padding for card content
        static let cardPadding: CGFloat = 16
        
        /// Spacing between elements in lists
        static let listSpacing: CGFloat = 8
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
    }
    #endif
}
