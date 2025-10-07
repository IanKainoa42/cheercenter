import Foundation

// MARK: - App Constants

/// Centralized constants for the CheerCenter application
struct AppConstants {
    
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
            "Stunts - Combination/Other",
            "Stunts - Dismount",
            "Standing Tumbling",
            "Running Tumbling",
            "Tosses"
        ]
        
        /// Mapping from section names to category names for skill editing
        static let categoryMapping: [String: String] = [
            "running tumbling": "Running Tumbling",
            "standing tumbling": "Standing Tumbling",
            "stunt": "Stunts - Combination/Other",
            "toss": "Tosses"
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
            NSLocalizedString("Front Spot", comment: "Stunt position name")
        ]
    }
    
    // MARK: - UI Constants
    
    struct UI {
        static let cornerRadius = 12.0
        static let smallCornerRadius = 8.0
        static let buttonPadding = 24.0
        static let smallPadding = 8.0
        static let mediumPadding = 16.0
        static let largePadding = 24.0
        static let progressViewScale = 1.2
    }
}
