//
//  SkillConstants.swift
//  CheerCenter
//
//  Created by Ian Richardson on 12/28/25.
//

import Foundation

/// Centralized constants for skill properties to avoid magic strings and ensure consistency.
public struct SkillConstants {

    /// Difficulty levels for skills
    public struct Difficulty {
        public static let levelAppropriate = "Level Appropriate"
        public static let advanced = "Advanced Level Appropriate"
        public static let elite = "Elite Level Appropriate"
    }

    /// Categories for skills
    public struct Category {
        public static let stunts = "Stunts"
        public static let tosses = "Tosses"
        public static let standingTumbling = "Standing Tumbling"
        public static let runningTumbling = "Running Tumbling"
        public static let jumps = "Jumps"
        public static let pyramid = "Pyramid"

        // Stunt Subcategories
        public static let stuntsInversion = "Stunts - Inversion Style"
        public static let stuntsRelease = "Stunts - Release Style"
        public static let stuntsTwisting = "Stunts - Twisting"
        public static let stuntsDismount = "Stunts - Dismount"
        public static let stuntsCombination = "Stunts - Combination/Other"
    }
}
