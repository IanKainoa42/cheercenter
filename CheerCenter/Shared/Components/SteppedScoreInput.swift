//
//  SteppedScoreInput.swift
//  CheerCenter
//
//  Created for architectural standardization.
//  Unified component for decimal score entry with increment/decrement buttons and haptic feedback.
//

import SwiftUI
import SwiftIanKit
import UIKit

struct SteppedScoreInput: View {
    // MARK: - Bindings
    @Binding var value: Double

    // MARK: - Configuration
    var range: ClosedRange<Double> = 0...10
    var step: Double = 0.1
    var precision: Int = 1
    var showSlider: Bool = false
    var showTextField: Bool = true
    var color: Color = AppConfiguration.Colors.primary
    var label: String // For accessibility

    // MARK: - Internal State
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 12) {
            // Decrement Button
            StepperButton(
                systemName: "minus",
                color: color,
                accessibilityLabel: "Decrease \(label)"
            ) {
                decrement()
            }
            .disabled(value <= range.lowerBound)
            .opacity(value <= range.lowerBound ? 0.5 : 1.0)

            // Slider (Optional)
            if showSlider {
                Slider(value: $value, in: range, step: step)
                    .tint(color)
                    .accessibilityLabel(label)
            }

            // Direct Input Field (Optional)
            if showTextField {
                TextField("0.0", value: $value, format: .number)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.center)
                    .frame(width: 60)
                    .textFieldStyle(.roundedBorder)
                    .accessibilityLabel("\(label) Text Input")
                    .focused($isFocused)
                    .onChange(of: isFocused) { _, focused in
                        if !focused {
                            validateInput()
                        }
                    }
                    .accessibilityLabel("\(label) value")
            }

            // Increment Button
            StepperButton(
                systemName: "plus",
                color: color,
                accessibilityLabel: "Increase \(label)"
            ) {
                increment()
            }
            .disabled(value >= range.upperBound)
            .opacity(value >= range.upperBound ? 0.5 : 1.0)
        }
    }

    // MARK: - Actions

    private func increment() {
        if value < range.upperBound {
            let newValue = value + step
            value = rounded(newValue)
            triggerHapticFeedback()
        }
    }

    private func decrement() {
        if value > range.lowerBound {
            let newValue = value - step
            value = rounded(newValue)
            triggerHapticFeedback()
        }
    }

    private func validateInput() {
        if value < range.lowerBound {
            value = range.lowerBound
        } else if value > range.upperBound {
            value = range.upperBound
        }
        value = rounded(value)
    }

    private func rounded(_ val: Double) -> Double {
        let multiplier = pow(10.0, Double(precision))
        return (val * multiplier).rounded() / multiplier
    }

    private func triggerHapticFeedback() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
    }
}

// MARK: - Helper Components

fileprivate struct StepperButton: View {
    let systemName: String
    let color: Color
    let accessibilityLabel: String?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.body) // Slightly smaller than title3 for better fit in compact rows
                .fontWeight(.bold)
                .frame(width: 32, height: 32) // Compact visual size
                .background(color.opacity(0.15))
                .foregroundColor(color)
                .clipShape(Circle())
                .accessibilityHidden(true)
                // Ensure minimum touch target for accessibility even if visual is small
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel ?? systemName)
    }
}

// MARK: - Preview

struct SteppedScoreInput_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: 20) {
            SteppedScoreInput(
                value: .constant(2.5),
                range: 0...5,
                step: 0.1,
                showSlider: false,
                label: "Deduction"
            )

            SteppedScoreInput(
                value: .constant(8.8),
                range: 0...10,
                step: 0.1,
                showSlider: true,
                showTextField: true,
                label: "Score"
            )
        }
        .padding()
    }
}
