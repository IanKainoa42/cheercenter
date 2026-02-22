//
//  SelectionChips.swift
//  CheerCenter
//
//  Created for architectural standardization.
//  Reusable component for rendering grid-based selection buttons, primarily used by DeductionEditorView.
//

import SwiftUI

/// A reusable chip component for selection interfaces.
/// Displays a title and supports selected/unselected states with appropriate styling.
struct SelectableChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption)
                .fontWeight(isSelected ? .semibold : .regular)
                .foregroundColor(isSelected ? .white : .primary)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(isSelected ? Color.blue : Color(.systemGray5))
                .cornerRadius(AppConfiguration.UI.largeCornerRadius)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
