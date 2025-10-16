import SwiftUI

// MARK: - Navigation Bar Constraint Fix

extension View {
    /// Fixes Auto Layout constraint violations in navigation bar buttons
    /// by ensuring proper sizing and avoiding conflicting constraints
    func fixNavigationBarConstraints() -> some View {
        self
            .onAppear {
                // Fix navigation bar button constraint issues
                DispatchQueue.main.async {
                    if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                       let window = windowScene.windows.first {
                        fixNavigationBarConstraints(in: window)
                    }
                }
            }
    }
    
    private func fixNavigationBarConstraints(in window: UIWindow) {
        // Find navigation bar and fix constraint issues
        func fixConstraints(in view: UIView) {
            for subview in view.subviews {
                // Fix button bar constraint issues
                if subview.isKind(of: NSClassFromString("_UIButtonBar") ?? UIView.self) {
                    subview.translatesAutoresizingMaskIntoConstraints = false
                    
                    // Remove conflicting width constraints
                    subview.constraints.forEach { constraint in
                        if constraint.firstAttribute == .width && constraint.constant == 0 {
                            constraint.isActive = false
                        }
                    }
                }
                
                // Recursively fix constraints in subviews
                fixConstraints(in: subview)
            }
        }
        
        fixConstraints(in: window)
    }
}
