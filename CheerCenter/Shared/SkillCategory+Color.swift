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


        if categoryName.localizedCaseInsensitiveContains("stunt") || categoryName.localizedCaseInsensitiveContains("coed") {
            return .red
        } else if categoryName.localizedCaseInsensitiveContains("pyramid") {
            return .orange
        } else if categoryName.localizedCaseInsensitiveContains("toss") {
            return .yellow
        } else if categoryName.localizedCaseInsensitiveContains("jump") {
            return .green
        } else if categoryName.localizedCaseInsensitiveContains("running") {
            return .blue
        } else if categoryName.localizedCaseInsensitiveContains("standing") {
            return .purple
        } else {
            // Default/Fallback color
            return .gray
        }
    }
}
