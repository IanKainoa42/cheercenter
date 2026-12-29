//
//  DifficultyCategoryBadge.swift
//  CheerCenter
//

import SwiftUI

/// Neutral badge + ink brand icon for United difficulty categories.
struct DifficultyCategoryBadge: View {
    let category: RoutineDifficultyCategoryType
    var diameter: CGFloat = 34
    var iconSize: CGFloat = 16

    var body: some View {
        Circle()
            .fill(AppConfiguration.Colors.tertiaryBackground)
            .frame(width: diameter, height: diameter)
            .overlay(
                BrandIconView(icon: category.brandIcon, size: iconSize)
            )
            .accessibilityHidden(true)
    }
}