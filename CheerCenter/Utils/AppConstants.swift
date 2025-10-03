import Foundation

// MARK: - App Constants

/// Centralized constants for the CheerCenter application
struct AppConstants {
    
    // MARK: - Quantity Limits
    
    struct QuantityLimits {
        static let minQuantity = 1
        static let maxQuantity = 10
    }
    
    // MARK: - Default Categories
    
    struct DefaultCategories {
        static let all = "All"
        static let categories = [
            "All",
            "Stunts - Release Style",
            "Stunts - Inversion Style", 
            "Stunts - Twisting",
            "Stunts - Combination/Other",
            "Stunts - Dismount",
            "Standing Tumbling",
            "Running Tumbling",
            "Tosses"
        ]
    }
    
    // MARK: - Animation Durations
    
    struct AnimationDurations {
        static let short = 0.1
        static let medium = 0.3
        static let long = 0.5
    }
    
    // MARK: - UI Constants
    
    struct UI {
        static let cornerRadius = 12.0
        static let smallCornerRadius = 8.0
        static let buttonPadding = 24.0
        static let smallPadding = 8.0
        static let mediumPadding = 16.0
        static let largePadding = 24.0
    }
}
