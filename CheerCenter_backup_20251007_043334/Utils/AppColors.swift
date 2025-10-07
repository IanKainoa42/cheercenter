//
//  AppColors.swift
//  CheerCenter
//
//  Created by Ian Richardson on 9/5/25.
//

import SwiftUI
import UIKit

// MARK: - App Color System

/// Centralized color utilities for consistent theming across the app
/// Provides semantic color names and brand colors for easy maintenance
struct AppColors {
    // MARK: - Brand Colors
    
    /// Primary brand color - used for main actions and highlights
    static let primary = named("PrimaryColor", fallback: .blue)
    
    /// Secondary brand color - used for secondary actions and accents
    static let secondary = named("SecondaryColor", fallback: .gray)
    
    /// Accent brand color - used for highlights and emphasis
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
    
    /// Gold color - used for premium highlights (e.g., MVP)
    static let gold = Color(red: 1.0, green: 0.84, blue: 0.0)
    
    // MARK: - Background Colors
    
    /// Primary background color
    static let background = named("BackgroundColor", fallback: Color(.systemBackground))
    
    /// Secondary background color
    static let secondaryBackground = named("SecondaryBackgroundColor", fallback: Color(.secondarySystemBackground))
    
    /// Tertiary background color
    static let tertiaryBackground = named("TertiaryBackgroundColor", fallback: Color(.tertiarySystemBackground))
    
    /// Card background color
    static let cardBackground = named("CardBackgroundColor", fallback: Color(.systemBackground))
    
    // MARK: - Text Colors
    
    /// Primary text color
    static let text = named("TextColor", fallback: Color(.label))
    
    /// Secondary text color
    static let secondaryText = named("SecondaryTextColor", fallback: Color(.secondaryLabel))
    
    /// Tertiary text color
    static let tertiaryText = named("TertiaryTextColor", fallback: Color(.tertiaryLabel))
    
    /// Placeholder text color
    static let placeholderText = named("PlaceholderTextColor", fallback: Color(.placeholderText))
    
    // MARK: - Border Colors
    
    /// Primary border color
    static let border = named("BorderColor", fallback: Color(.separator))
    
    /// Secondary border color
    static let secondaryBorder = named("SecondaryBorderColor", fallback: Color(.opaqueSeparator))
    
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
