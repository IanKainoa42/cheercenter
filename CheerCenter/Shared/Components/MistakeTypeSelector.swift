//
//  MistakeTypeSelector.swift
//  CheerCenter
//
//  Created for architectural standardization.
//  Reusable horizontal scrollable or grid selector for mistake types.
//

import Foundation
import SwiftUI

/// Reusable selector for mistake types (PerformanceStatus).
struct MistakeTypeSelector: View {
    @Binding var selection: PerformanceStatus?
    let availableTypes: [PerformanceStatus]

    enum SelectorStyle {
        case capsule
        case card
    }

    enum SelectorLayout {
        case horizontal
        case grid(columns: [GridItem])
    }

    var style: SelectorStyle = .capsule
    var layout: SelectorLayout = .horizontal
    var showPoints: Bool = false

    // Optional callback for when a selection is made (useful if immediate action is needed)
    var onSelection: ((PerformanceStatus) -> Void)? = nil

    var body: some View {
        switch layout {
        case .horizontal:
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    items
                }
                .padding(.horizontal, 1) // Avoid clipping shadows if any
            }
        case .grid(let columns):
            LazyVGrid(columns: columns, spacing: 8) {
                items
            }
        }
    }

    private var items: some View {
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
                content(for: type)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(selection == type ? .isSelected : [])
            .accessibilityLabel(accessibilityLabel(for: type))
            .accessibilityHint(accessibilityHint(for: type))
        }
    }

    @ViewBuilder
    private func content(for type: PerformanceStatus) -> some View {
        switch style {
        case .capsule:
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

        case .card:
            VStack(spacing: 4) {
                Text(type.rawValue)
                    .font(.caption)
                    .fontWeight(.medium)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)

                if showPoints {
                    Text("-\(type.recommendedDeduction.formatted(.number.precision(.fractionLength(2))))")
                        .font(.caption2)
                        .foregroundColor(selection == type ? .white.opacity(0.8) : type.color)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(minHeight: 44)
            .frame(maxWidth: .infinity)
            .background(
                selection == type ? type.color : Color(.systemGray5)
            )
            .foregroundColor(selection == type ? .white : .primary)
            .cornerRadius(8)
        }
    }

    private func accessibilityLabel(for type: PerformanceStatus) -> String {
        if showPoints {
            return "Add \(type.rawValue), \(type.recommendedDeduction.formatted(.number.precision(.fractionLength(2)))) points"
        }
        return type.rawValue
    }

    private func accessibilityHint(for type: PerformanceStatus) -> String {
        if style == .card {
            return "Adds this mistake to the session"
        }
        return "Double tap to select \(type.rawValue)"
    }
}
