//
//  SkillCategoryConstants.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/18/25.
//

import Foundation

/// Shared constants for skill categories across all skill addition interfaces
/// Ensures consistency between AddSkillView, BulkAddSkillsView, AthleteSkillSelectionView, and StuntsTab
struct SkillCategoryConstants {
    /// Main categories displayed in tabs across all skill addition interfaces
    static let mainCategories = [
        "All",
        "Stunts",
        "Tosses",
        "Standing Tumbling",
        "Running Tumbling",
        "Jumps",
        "Pyramid",
    ]

    /// Stunt-specific category names used in Core Data filtering
    /// These match the category names stored in the database
    struct StuntCategories {
        static let stunt = "Stunt"
        static let stunts = "Stunts"
        static let toss = "Toss"
        static let tosses = "Tosses"
        static let pyramid = "Pyramid"
        static let coed = "Coed"
    }

    /// Helper function to get all stunt-related category names for filtering
    static var allStuntCategoryNames: [String] {
        [
            StuntCategories.stunt,
            StuntCategories.stunts,
            StuntCategories.toss,
            StuntCategories.tosses,
            StuntCategories.pyramid,
            StuntCategories.coed,
        ]
    }

    /// Helper function to check if a category name is stunt-related
    static func isStuntCategory(_ categoryName: String) -> Bool {
        let name = categoryName.lowercased()
        return allStuntCategoryNames.contains { name.contains($0.lowercased()) }
    }

    /// Helper function to check if a category name is toss-related
    static func isTossCategory(_ categoryName: String) -> Bool {
        let name = categoryName.lowercased()
        let tossKeywords = [StuntCategories.toss, StuntCategories.tosses]
        return tossKeywords.contains { name.contains($0.lowercased()) }
    }
}
