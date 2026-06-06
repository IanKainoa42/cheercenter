//
//  ViewExtensions.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import Combine
import SwiftUI
#if canImport(UIKit)
#endif

// MARK: - Shared View Extensions

extension View {
    /// Adds a standardized full-screen loading overlay to any view
    func loadingOverlay(isLoading: Bool, message: String? = nil) -> some View {
        self.modifier(LoadingOverlayModifier(isLoading: isLoading, message: message))
    }
    
    /// Adds the app-specific primary button style
    func appPrimaryButtonStyle() -> some View {
        self.buttonStyle(CheerCenter.PrimaryButtonStyle())
    }

    /// Adds the app-specific secondary button style
    func appSecondaryButtonStyle() -> some View {
        self.buttonStyle(CheerCenter.SecondaryButtonStyle())
    }

    /// Adds the app-specific destructive button style
    func appDestructiveButtonStyle() -> some View {
        self.buttonStyle(CheerCenter.DestructiveButtonStyle())
    }

    /// Adds standard overline styling (uppercase, secondary, caption2) for inline labels
    func overlineStyle() -> some View {
        self.modifier(OverlineTextModifier())
    }
    
#if canImport(UIKit)
#endif
}

// MARK: - Loading Overlay Modifier

struct LoadingOverlayModifier: ViewModifier {
    let isLoading: Bool
    let message: String?

    func body(content: Content) -> some View {
        content
            .disabled(isLoading)
            .overlay {
                if isLoading {
                    LoadingOverlayView(message: message ?? "Loading...")
                }
            }
    }
}

// MARK: - Text Modifiers

struct OverlineTextModifier: ViewModifier {
    func body(content: Content) -> some View {
        // We do not apply `.foregroundColor` here because SwiftUI prioritizes innermost
        // color modifiers. If a view specifies a different color *after* this modifier,
        // `.secondary` would unexpectedly override it. Callers should apply `.foregroundColor`
        // themselves if they need `.secondary`.
        content
            .font(.caption2)
            .textCase(.uppercase)
    }
}

// MARK: - Button Styles

/// Primary button style for main actions
struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(maxWidth: .infinity)
            .padding()
            .background(AppConfiguration.Colors.primary)
            .foregroundColor(.white)
            .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
            .fontWeight(.semibold)
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

/// Secondary button style for secondary actions
struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(maxWidth: .infinity)
            .padding()
            .background(AppConfiguration.Colors.secondaryBackground)
            .foregroundColor(AppConfiguration.Colors.text)
            .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
            .fontWeight(.medium)
            .overlay(
                RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                    .stroke(AppConfiguration.Colors.border, lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

/// Destructive button style for dangerous actions
struct DestructiveButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(maxWidth: .infinity)
            .padding()
            .background(AppConfiguration.Colors.error)
            .foregroundColor(.white)
            .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
            .fontWeight(.semibold)
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}
