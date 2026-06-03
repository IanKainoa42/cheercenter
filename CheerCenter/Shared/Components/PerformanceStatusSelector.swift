//
//  PerformanceStatusSelector.swift
//  CheerCenter
//
//  Created for architectural standardization.
//  Reusable horizontal scrollable or grid selector for mistake types.
//

import CheerRulesKit
import Foundation
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Reusable selector for mistake types (PerformanceStatus).
struct PerformanceStatusSelector: View {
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
                HStack(spacing: AppConfiguration.UI.smallPadding) {
                    items
                }
                .padding(.horizontal, 1) // Avoid clipping shadows if any
            }
        case .grid(let columns):
            LazyVGrid(columns: columns, spacing: AppConfiguration.UI.smallPadding) {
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

                // Haptic feedback
                #if os(iOS)
                if type.isHit {
                    let generator = UINotificationFeedbackGenerator()
                    generator.notificationOccurred(.success)
                } else if type.isMajorFault {
                    let generator = UINotificationFeedbackGenerator()
                    generator.notificationOccurred(.error)
                } else {
                    let generator = UIImpactFeedbackGenerator(style: .light)
                    generator.impactOccurred()
                }
                #endif
            }) {
                content(for: type)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(selection == type ? [.isButton, .isSelected] : [.isButton])
            .accessibilityLabel(accessibilityLabel(for: type))
            .accessibilityHint(accessibilityHint(for: type))
        }
    }

    @ViewBuilder
    private func content(for type: PerformanceStatus) -> some View {
        switch style {
        case .capsule:
            HStack(spacing: AppConfiguration.UI.smallPadding - 2) {
                Image(systemName: type.iconName)
                    .font(.caption)
                    .accessibilityHidden(true)
                Text(type.rawValue)
                    .font(.caption)
                    .fontWeight(.medium)
            }
            .padding(.horizontal, AppConfiguration.UI.mediumPadding)
            .frame(height: 44)
            .background(
                selection == type
                    ? type.color : AppConfiguration.Colors.tertiaryBackground
            )
            .foregroundColor(selection == type ? .white : .primary)
            .clipShape(Capsule())

        case .card:
            VStack(spacing: 4) {
                Image(systemName: type.iconName)
                    .font(.headline)
                    .foregroundColor(selection == type ? .white : type.color)
                    .accessibilityHidden(true)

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
            .padding(.horizontal, AppConfiguration.UI.smallPadding + 4)
            .padding(.vertical, AppConfiguration.UI.smallPadding)
            .frame(minHeight: 44)
            .frame(maxWidth: .infinity)
            .background(
                selection == type ? type.color : AppConfiguration.Colors.secondaryBackground
            )
            .foregroundColor(selection == type ? .white : .primary)
            .cornerRadius(AppConfiguration.UI.smallCornerRadius)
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
        return "Selects \(type.rawValue)"
    }
}
