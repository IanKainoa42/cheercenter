import SwiftUI

struct LoadingScreen: View {
    @State private var progress: Double = 0.0
    @State private var loadingText: String = "Initializing..."
    @State private var isAnimating = false

    let onComplete: () -> Void

    private let loadingSteps = [
        "Initializing...",
        "Loading Core Data...",
        "Setting up services...",
        "Preparing interface...",
        "Almost ready...",
    ]

    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                gradient: Gradient(colors: [
                    AppConfiguration.Colors.primary.opacity(0.8),
                    Color.purple.opacity(0.6),
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 30) {
                // App Logo/Icon area
                VStack(spacing: 20) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 80))
                        .foregroundColor(.white)
                        .scaleEffect(isAnimating ? 1.1 : 1.0)
                        .animation(
                            Animation.easeInOut(duration: 1.0)
                                .repeatForever(autoreverses: true),
                            value: isAnimating
                        )
                        .accessibilityHidden(true)

                    Text("CheerCenter")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                }

                // Progress section
                VStack(spacing: 20) {
                    // Progress bar
                    VStack(spacing: 10) {
                        ProgressView(value: progress, total: 1.0)
                            .progressViewStyle(LinearProgressViewStyle(tint: .white))
                            .scaleEffect(x: 1, y: 2, anchor: .center)
                            .frame(width: 250)
                            .accessibilityHidden(true)

                        Text("\(Int(progress * 100))%")
                            .font(.headline)
                            .foregroundColor(.white)
                    }

                    // Loading text
                    Text(loadingText)
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.9))
                        .multilineTextAlignment(.center)
                        .animation(.easeInOut(duration: 0.5), value: loadingText)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Loading progress")
                .accessibilityValue("\(Int(progress * 100)) percent. \(loadingText)")

                // Spinning indicator
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    .scaleEffect(1.2)
                    .accessibilityHidden(true)
            }
        }
        .onAppear {
            startLoadingSequence()
        }
    }

    private func startLoadingSequence() {
        isAnimating = true

        Task {
            // Simulate loading steps with realistic timing
            let stepDuration: UInt64 = 800_000_000 // 0.8s
            let totalSteps = loadingSteps.count

            for (index, step) in loadingSteps.enumerated() {
                withAnimation(.easeInOut(duration: 0.3)) {
                    loadingText = step
                    progress = Double(index + 1) / Double(totalSteps)
                }
                try? await Task.sleep(nanoseconds: stepDuration)
            }

            // Complete loading after all steps
            try? await Task.sleep(nanoseconds: 500_000_000) // 0.5s
            withAnimation(.easeInOut(duration: 0.5)) {
                progress = 1.0
                loadingText = "Ready!"
            }

            // Call completion after a brief delay
            try? await Task.sleep(nanoseconds: 800_000_000) // 0.8s
            onComplete()
        }
    }
}

#Preview {
    LoadingScreen {
        AppLogger.info("LoadingScreen onComplete triggered in preview", category: .ui)
    }
}
