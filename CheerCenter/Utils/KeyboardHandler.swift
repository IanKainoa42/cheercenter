import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Utility for handling keyboard notifications safely
@MainActor
class KeyboardHandler: ObservableObject {
    @Published var isKeyboardVisible = false
    @Published var keyboardHeight: CGFloat = 0
    
    private var keyboardObservers: [NSObjectProtocol] = []
    
    init() {
        setupKeyboardObservers()
    }
    
    deinit {
        // Remove observers synchronously to avoid Task issues in deinit
        keyboardObservers.forEach { NotificationCenter.default.removeObserver($0) }
        keyboardObservers.removeAll()
    }
    
    private func setupKeyboardObservers() {
        // Only add observers if we're not in a test environment
        guard !isRunningTests else { return }
        
        let willShowObserver = NotificationCenter.default.addObserver(
            forName: UIResponder.keyboardWillShowNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            Task { @MainActor in
                self?.handleKeyboardWillShow(notification)
            }
        }
        
        let willHideObserver = NotificationCenter.default.addObserver(
            forName: UIResponder.keyboardWillHideNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            Task { @MainActor in
                self?.handleKeyboardWillHide(notification)
            }
        }
        
        keyboardObservers = [willShowObserver, willHideObserver]
    }
    
    private func removeKeyboardObservers() {
        keyboardObservers.forEach { NotificationCenter.default.removeObserver($0) }
        keyboardObservers.removeAll()
    }
    
    private func handleKeyboardWillShow(_ notification: Notification) {
        // Only process if keyboard is actually becoming visible
        guard !isKeyboardVisible else { return }
        
        if let keyboardFrame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect,
           keyboardFrame.height > 0 {
            isKeyboardVisible = true
            keyboardHeight = keyboardFrame.height
        }
    }
    
    private func handleKeyboardWillHide(_ notification: Notification) {
        // Only process if keyboard is actually visible
        guard isKeyboardVisible else { return }
        
        isKeyboardVisible = false
        keyboardHeight = 0
    }
}

/// SwiftUI modifier for safe keyboard handling
struct KeyboardAwareModifier: ViewModifier {
    @StateObject private var keyboardHandler = KeyboardHandler()
    
    func body(content: Content) -> some View {
        content
            .environmentObject(keyboardHandler)
    }
}

extension View {
    /// Adds safe keyboard handling to a view
    func keyboardAware() -> some View {
        modifier(KeyboardAwareModifier())
    }
}
