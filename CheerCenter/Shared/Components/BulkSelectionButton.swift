//
//  BulkSelectionButton.swift
//  CheerCenter
//

import SwiftUI
import UIKit

/// A standardized button for bulk selection actions (e.g., "Select All" / "Deselect All").
/// Enforces consistent typography, hit target sizing, and haptic feedback across the app.
struct BulkSelectionButton: View {
    let isSelectedAll: Bool
    let action: () -> Void
    var foregroundColor: Color? = nil
    var alignment: Alignment = .center

    var body: some View {
        Button(action: {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            action()
        }) {
            Text(isSelectedAll ? "Deselect All" : "Select All")
                .font(.subheadline)
                .foregroundColor(foregroundColor)
                .frame(minWidth: 44, minHeight: 44, alignment: alignment)
                .contentShape(Rectangle())
                .accessibilityValue(isSelectedAll ? "All Selected" : "None Selected")
        }
    }
}

#Preview {
    VStack {
        BulkSelectionButton(isSelectedAll: false) {}
        BulkSelectionButton(isSelectedAll: true) {}
    }
}
