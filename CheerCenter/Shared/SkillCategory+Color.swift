//
//  SkillCategory+Color.swift
//  CheerCenter
//
//  Created by User on 1/27/26.
//

import SwiftUI

extension SkillCategoryConstants {

    /// Returns the color associated with a skill category
    static func color(for categoryName: String) -> Color {
        let normalizedName = categoryName.lowercased()

        if normalizedName.contains("stunt") || normalizedName.contains("coed") {
            return .red
        } else if normalizedName.contains("pyramid") {
            return .orange
        } else if normalizedName.contains("toss") {
            return .yellow
        } else if normalizedName.contains("jump") {
            return .green
        } else if normalizedName.contains("running") {
            return .blue
        } else if normalizedName.contains("standing") {
            return .purple
        } else {
            // Default/Fallback color
            return .gray
        }
    }
}
