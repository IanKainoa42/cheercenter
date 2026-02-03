//
//  MistakeTypeSelector.swift
//  CheerCenter
//
//  Created for architectural standardization.
//  Reusable horizontal scrollable selector for mistake types.
//

import SwiftUI

/// Reusable horizontal scrollable selector for mistake types (PerformanceStatus).
struct MistakeTypeSelector: View {
    @Binding var selection: PerformanceStatus?
    let availableTypes: [PerformanceStatus]

    // Optional callback for when a selection is made (useful if immediate action is needed)
    var onSelection: ((PerformanceStatus) -> Void)? = nil

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(availableTypes) { type in
                    Button(action: {
                        if selection == type {
                            // Optional: Deselect if tapping the same one?
                            // Usually for mistake types we just keep it selected.
                            // But let's allow re-triggering logic if needed.
                        }
                        selection = type
                        onSelection?(type)
                    }) {
                        Text(type.rawValue)
                            .font(.caption)
                            .fontWeight(.medium)
                            .padding(.horizontal, 16)
                            .frame(height: 44)
                            .background(
                                selection == type
                                    ? type.color : Color.gray.opacity(0.2)
                            )
                            .foregroundColor(selection == type ? .white : .primary)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selection == type ? .isSelected : [])
                    .accessibilityLabel(type.rawValue)
                    .accessibilityHint("Double tap to select \(type.rawValue)")
                }
            }
            .padding(.horizontal, 1) // Avoid clipping shadows if any
        }
    }
}
