import SwiftUI

/// A view modifier that presents a standardized full-screen loading overlay.
/// This consolidates duplicate overlay logic across the app.
struct LoadingOverlayModifier: ViewModifier {
    let isLoading: Bool
    let message: String
    let scale: CGFloat

    func body(content: Content) -> some View {
        content
            .overlay {
                if isLoading {
                    ZStack {
                        Color(uiColor: .systemBackground).opacity(0.7)
                            .ignoresSafeArea()
                        LoadingStateView(message: message, scale: scale)
                            .padding()
                            .background(.ultraThinMaterial)
                            .cornerRadius(AppConfiguration.UI.largeCornerRadius)
                    }
                    .transition(.opacity)
                }
            }
    }
}

extension View {
    /// Applies a standardized full-screen loading overlay when `isLoading` is true.
    func loadingOverlay(isLoading: Bool, message: String, scale: CGFloat = 1.0) -> some View {
        self.modifier(LoadingOverlayModifier(isLoading: isLoading, message: message, scale: scale))
    }
}
