import SwiftUI

/// A reusable loading overlay view
struct LoadingOverlayView: View {
    let message: String

    var body: some View {
        ZStack {
            Color(uiColor: .systemBackground).opacity(0.7)
                .ignoresSafeArea()

            VStack(spacing: 12) {
                PulsingDotsView()
                Text(message)
                    .font(.headline)
                    .foregroundColor(.primary)
            }
            .padding(AppConfiguration.UI.largePadding)
            .background(.ultraThinMaterial)
            .cornerRadius(AppConfiguration.UI.largeCornerRadius)
            .accessibilityElement(children: .combine)
            .accessibilityLabel(message)
        }
        .transition(.opacity)
    }
}

/// A pulsing dots animation component
struct PulsingDotsView: View {
    @State private var scale: CGFloat = 1.0
    private let dotCount = 3
    private let animation = Animation.easeInOut(duration: 0.6).repeatForever(autoreverses: true)

    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<dotCount, id: \.self) { index in
                Circle()
                    .frame(width: 10, height: 10)
                    .foregroundColor(.secondary)
                    .scaleEffect(scale)
                    .animation(
                        animation.delay(Double(index) * 0.2),
                        value: scale
                    )
            }
        }
        .onAppear {
            scale = 0.5
        }
    }
}

/// A modifier to conditionally overlay a LoadingOverlayView
struct LoadingOverlayModifier: ViewModifier {
    let isLoading: Bool
    let message: String

    func body(content: Content) -> some View {
        content
            .overlay {
                if isLoading {
                    LoadingOverlayView(message: message)
                }
            }
    }
}

extension View {
    /// Applies a conditional full-screen loading overlay
    func loadingOverlay(isLoading: Bool, message: String) -> some View {
        self.modifier(LoadingOverlayModifier(isLoading: isLoading, message: message))
    }
}

#Preview("LoadingOverlayView") {
    ZStack {
        AppConfiguration.Colors.primary.opacity(0.3)
        LoadingOverlayView(message: "Syncing data…")
    }
}
