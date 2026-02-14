//
//  SteppedScoreInput.swift
//  CheerCenter
//
//  Created by Palette on 10/4/25.
//

import SwiftUI

/// A component for inputting decimal scores with increment/decrement buttons and direct entry.
struct SteppedScoreInput: View {
    @Binding var value: Double
    var range: ClosedRange<Double> = 0...10
    var step: Double = 0.1
    /// Optional label for accessibility context (e.g. "Stunt Execution")
    var label: String? = nil

    // Internal state for formatting
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 0) {
            // Decrement Button
            Button(action: decrement) {
                Image(systemName: "minus")
                    .font(.system(size: 14, weight: .bold))
                    .frame(width: 32, height: 32)
                    .contentShape(Rectangle())
                    .foregroundColor(AppConfiguration.Colors.primary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(decrementLabel)
            .accessibilityHint("Decreases by \(step)")

            // Value Input
            // Using .number format with max 1 decimal place
            TextField("0.0", value: $value, format: .number.precision(.fractionLength(0...1)))
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.center)
                .focused($isFocused)
                .frame(width: 60)
                .accessibilityLabel(valueLabel)
                .accessibilityValue(String(format: "%.1f", value))

            // Increment Button
            Button(action: increment) {
                Image(systemName: "plus")
                    .font(.system(size: 14, weight: .bold))
                    .frame(width: 32, height: 32)
                    .contentShape(Rectangle())
                    .foregroundColor(AppConfiguration.Colors.primary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(incrementLabel)
            .accessibilityHint("Increases by \(step)")
        }
        .padding(2)
        .background(AppConfiguration.Colors.secondaryBackground)
        .cornerRadius(AppConfiguration.UI.smallCornerRadius)
        .overlay(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                .stroke(isFocused ? AppConfiguration.Colors.primary : Color.clear, lineWidth: 1)
        )
    }

    private var decrementLabel: String {
        if let label = label {
            return "Decrease \(label) score"
        }
        return "Decrease score"
    }

    private var incrementLabel: String {
        if let label = label {
            return "Increase \(label) score"
        }
        return "Increase score"
    }

    private var valueLabel: String {
        if let label = label {
            return "\(label) score"
        }
        return "Score value"
    }

    private func increment() {
        let newValue = (value + step)
        // Simple rounding to avoid floating point errors like 0.3000000000004
        let roundedValue = (newValue * 10).rounded() / 10
        if roundedValue <= range.upperBound {
            value = roundedValue
            triggerHaptic()
        }
    }

    private func decrement() {
        let newValue = (value - step)
        let roundedValue = (newValue * 10).rounded() / 10
        if roundedValue >= range.lowerBound {
            value = roundedValue
            triggerHaptic()
        }
    }

    private func triggerHaptic() {
        HapticFeedback.light()
    }
}
