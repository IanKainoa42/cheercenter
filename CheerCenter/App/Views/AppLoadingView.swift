//
//  AppLoadingView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import SwiftUI

// MARK: - App Loading View Components

/// Main app loading view with progress tracking and smooth animations
struct AppLoadingView: View {
    @Binding var progress: Double
    @Binding var message: String
    @Binding var stepName: String?
    @Binding var stepDetails: String?
    @Binding var startTime: CFAbsoluteTime?

    @State private var isAnimating = false
    @State private var elapsedTime: TimeInterval = 0

    var body: some View {
        ZStack {
            LoadingBackgroundGradient()

            ScrollView {
                VStack(spacing: 30) {
                    LoadingAppIconSection(isAnimating: $isAnimating)
                    LoadingProgressSection(
                        progress: $progress,
                        message: $message,
                        stepName: $stepName,
                        stepDetails: $stepDetails,
                        elapsedTime: elapsedTime
                    )
                    LoadingIndicator(isAnimating: $isAnimating)
                }
                .padding(LoadingConstants.containerPadding)
            }
        }
        .onAppear {
            isAnimating = true
        }
        .onDisappear {
            isAnimating = false
        }
        .onReceive(
            Timer.publish(every: LoadingConstants.timerInterval, on: .main, in: .common)
                .autoconnect()
        ) { _ in
            guard isAnimating else { return }
            if let start = startTime {
                // ⚡ Bolt: Replace Date() instantiation with CFAbsoluteTimeGetCurrent() to eliminate heap allocations per tick
                elapsedTime = CFAbsoluteTimeGetCurrent() - start
            }
        }
    }
}

// MARK: - Loading Constants

/// Centralized constants for loading screen layout and animations
private enum LoadingConstants {
    static let containerPadding: CGFloat = 40
    static let iconSize: CGFloat = 80
    static let iconAnimationDuration: Double = 1.5
    static let progressBarScale: CGFloat = 2
    static let horizontalPadding: CGFloat = 40
    static let dotCount = 3
    static let dotSize: CGFloat = 8
    static let dotSpacing: CGFloat = 8
    static let animationDuration: Double = 0.6
    static let animationDelay: Double = 0.2
    static let timerInterval: TimeInterval = 0.1
}

// MARK: - Background

/// Background gradient for loading screen
private struct LoadingBackgroundGradient: View {
    var body: some View {
        LinearGradient(
            colors: [
                AppConfiguration.Colors.info.opacity(0.1),
                AppConfiguration.Colors.accent.opacity(0.1),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
    }
}

// MARK: - App Icon Section

/// App icon section with animated scaling
private struct LoadingAppIconSection: View {
    @Binding var isAnimating: Bool

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "person.3.fill")
                .font(.system(size: LoadingConstants.iconSize))
                .foregroundColor(AppConfiguration.Colors.info)
                .scaleEffect(isAnimating ? 1.1 : 1.0)
                .animation(
                    .easeInOut(duration: LoadingConstants.iconAnimationDuration)
                        .repeatForever(autoreverses: true),
                    value: isAnimating
                )
                .accessibilityLabel("CheerCenter app icon")

            Text("CheerCenter")
                .font(.largeTitle)
                .fontWeight(.bold)
                .foregroundColor(AppConfiguration.Colors.text)
        }
    }
}

// MARK: - Progress Section

/// Progress section with bar and message
private struct LoadingProgressSection: View {
    @Binding var progress: Double
    @Binding var message: String
    @Binding var stepName: String?
    @Binding var stepDetails: String?
    let elapsedTime: TimeInterval

    var body: some View {
        VStack(spacing: 20) {
            // Elapsed time
            HStack {
                Spacer()
                Text(formatElapsedTime(elapsedTime))
                    .font(.caption)
                    .foregroundColor(AppConfiguration.Colors.secondaryText.opacity(0.7))
                    .monospacedDigit()
            }
            .padding(.horizontal, LoadingConstants.horizontalPadding)

            // Progress bar
            VStack(spacing: 8) {
                HStack {
                    Text("Loading...")
                        .font(.headline)
                        .foregroundColor(AppConfiguration.Colors.text)

                    Spacer()

                    Text("\(Int(progress * 100))%")
                        .font(.subheadline)
                        .foregroundColor(AppConfiguration.Colors.secondaryText)
                        .monospacedDigit()
                }

                ProgressView(value: progress)
                    .progressViewStyle(LinearProgressViewStyle(tint: AppConfiguration.Colors.info))
                    .scaleEffect(x: 1, y: LoadingConstants.progressBarScale, anchor: .center)
                    .accessibilityLabel("Loading progress")
                    .accessibilityValue("\(Int(progress * 100)) percent complete")
            }
            .padding(.horizontal, LoadingConstants.horizontalPadding)

            // Step information
            VStack(spacing: 12) {
                // Current step name (if available)
                if let stepName = stepName {
                    HStack {
                        Image(systemName: "circle.fill")
                            .font(.caption2)
                            .foregroundColor(AppConfiguration.Colors.info)
                        Text(stepName)
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(AppConfiguration.Colors.text)
                        Spacer()
                    }
                    .padding(.horizontal, LoadingConstants.horizontalPadding)
                }

                // Current message
                Text(message)
                    .font(.subheadline)
                    .foregroundColor(AppConfiguration.Colors.secondaryText)
                    .multilineTextAlignment(.center)
                    .opacity(0.9)
                    .padding(.horizontal, LoadingConstants.horizontalPadding)
                    .accessibilityLabel("Loading status")
                    .accessibilityValue(message)

                // Step details (if available)
                if let details = stepDetails {
                    Text(details)
                        .font(.caption)
                        .foregroundColor(AppConfiguration.Colors.secondaryText.opacity(0.7))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, LoadingConstants.horizontalPadding)
                }
            }
        }
    }

    private func formatElapsedTime(_ time: TimeInterval) -> String {
        String(format: "%.1fs", time)
    }
}

// MARK: - Loading Indicator

/// Animated loading indicator with three dots
private struct LoadingIndicator: View {
    @Binding var isAnimating: Bool

    var body: some View {
        HStack(spacing: LoadingConstants.dotSpacing) {
            ForEach(0..<LoadingConstants.dotCount, id: \.self) { index in
                Circle()
                    .fill(AppConfiguration.Colors.info)
                    .frame(width: LoadingConstants.dotSize, height: LoadingConstants.dotSize)
                    .scaleEffect(isAnimating ? 1.0 : 0.5)
                    .animation(
                        .easeInOut(duration: LoadingConstants.animationDuration)
                            .repeatForever(autoreverses: true)
                            .delay(Double(index) * LoadingConstants.animationDelay),
                        value: isAnimating
                    )
            }
        }
        .accessibilityLabel("Loading indicator")
        .accessibilityHidden(true)  // Hide from accessibility since it's decorative
    }
}

// MARK: - Preview

#Preview {
    AppLoadingView(
        progress: .constant(0.6),
        message: .constant("Loading teams..."),
        stepName: .constant("Team Data"),
        stepDetails: .constant("Querying database..."),
        startTime: .constant(CFAbsoluteTimeGetCurrent() - 2.5)
    )
}
