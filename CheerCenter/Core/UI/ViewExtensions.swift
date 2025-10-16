//
//  ViewExtensions.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import Combine
import SwiftUI
#if canImport(UIKit)
import UIKit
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
        self.buttonStyle(.borderedProminent)
    }
    
    /// Adds a consistent button style for secondary actions
    func secondaryButtonStyle() -> some View {
        self.buttonStyle(.bordered)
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
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { notification in
                if let keyboardFrame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue {
                    keyboardHeight = keyboardFrame.cgRectValue.height
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
                keyboardHeight = 0
            }
    }
}
#endif
