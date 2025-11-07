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
    /// Adds a loading overlay to any view
    func loading(_ isLoading: Bool) -> some View {
        self.disabled(isLoading)
            .overlay(
                isLoading ?
                ProgressView()
                    .scaleEffect(0.8)
                : nil
            )
    }
    
    /// Adds a consistent button style for primary actions
    func primaryButtonStyle() -> some View {
        self.buttonStyle(PrimaryButtonStyle())
    }
    
    /// Adds a consistent button style for secondary actions
    func secondaryButtonStyle() -> some View {
        self.buttonStyle(SecondaryButtonStyle())
    }
    
    /// Adds a consistent button style for destructive actions
    func destructiveButtonStyle() -> some View {
        self.buttonStyle(DestructiveButtonStyle())
    }
    
#if canImport(UIKit)
    /// Adds keyboard awareness to any view
    func keyboardAware() -> some View {
        self.modifier(KeyboardAwareModifier())
    }
#endif
}

// MARK: - Keyboard Aware Modifier

#if canImport(UIKit)
struct KeyboardAwareModifier: ViewModifier {
    @State private var keyboardHeight: CGFloat = 0
    
    func body(content: Content) -> some View {
        content
            .padding(.bottom, keyboardHeight)
            .animation(.easeOut(duration: 0.25), value: keyboardHeight)
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { notification in
                Task { @MainActor in
                    if let keyboardFrame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue {
                        let height = keyboardFrame.cgRectValue.height
                        // Use animation duration from notification if available
                        if let duration = notification.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double {
                            withAnimation(.easeOut(duration: duration)) {
                                keyboardHeight = height
                            }
                        } else {
                            keyboardHeight = height
                        }
                    }
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { notification in
                Task { @MainActor in
                    if let duration = notification.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double {
                        withAnimation(.easeOut(duration: duration)) {
                            keyboardHeight = 0
                        }
                    } else {
                        keyboardHeight = 0
                    }
                }
            }
    }
}
#endif

// MARK: - Button Styles

/// Primary button style for main actions
struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(maxWidth: .infinity)
            .padding()
            .background(AppConfiguration.Colors.primary)
            .foregroundColor(.white)
            .cornerRadius(AppConfiguration.UI.cardCornerRadius)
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
            .cornerRadius(AppConfiguration.UI.cardCornerRadius)
            .fontWeight(.medium)
            .overlay(
                RoundedRectangle(cornerRadius: AppConfiguration.UI.cardCornerRadius)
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
            .cornerRadius(AppConfiguration.UI.cardCornerRadius)
            .fontWeight(.semibold)
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}
