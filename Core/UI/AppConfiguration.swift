import SwiftUI

/// Centralized configuration for app-wide constants and settings
/// Provides a single source of truth for colors, fonts, and other UI elements
public enum AppConfiguration {
    
    // MARK: - Color Palette
    
    /// Standardized color palette for the app
    public enum Colors {
        public static let accent = Color("AccentColor")
        public static let background = Color(.systemBackground)
        public static let secondaryBackground = Color(.secondarySystemBackground)
        public static let text = Color(.label)
        public static let secondaryText = Color(.secondaryLabel)
        
        public static let info = Color.blue
        public static let success = Color.green
        public static let warning = Color.orange
        public static let error = Color.red
    }
    
    // MARK: - Font Styles
    
    /// Standardized font styles
    public enum Fonts {
        public static let title = Font.largeTitle.bold()
        public static let headline = Font.headline
        public static let subheadline = Font.subheadline
        public static let body = Font.body
        public static let caption = Font.caption
    }
    
    // MARK: - Layout Constants
    
    /// Standardized layout constants
    public enum Layout {
        public static let cornerRadius: CGFloat = 12.0
        public static let padding: CGFloat = 16.0
        public static let spacing: CGFloat = 8.0
    }
}
