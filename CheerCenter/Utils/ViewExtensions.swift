import SwiftUI
import UIKit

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
    
    /// Adds keyboard awareness to any view
    func keyboardAware() -> some View {
        self.modifier(KeyboardAwareModifier())
    }
    
    /// Adds consistent error handling to any view
    func withErrorHandling(
        errorMessage: String? = nil,
        isLoading: Bool = false,
        onRetry: (() -> Void)? = nil
    ) -> some View {
        ErrorHandlingView(
            errorMessage: errorMessage,
            isLoading: isLoading,
            onRetry: onRetry
        ) {
            self
        }
    }
    
    /// Adds app state management to any view
    func withAppState() -> some View {
        self.environmentObject(AppStateManager.shared)
    }
    
    /// Adds navigation coordination to any view
    func withNavigationCoordinator() -> some View {
        self.environmentObject(NavigationCoordinator())
    }
}

// MARK: - Keyboard Aware Modifier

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
