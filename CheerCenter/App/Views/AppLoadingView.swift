//
//  AppLoadingView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import SwiftUI

// MARK: - App Loading View Components

/// Main app loading view with progress tracking and smooth animations
struct LoadingView: View {
    @Binding var progress: Double
    @Binding var message: String
    @State private var isAnimating = false
    
    var body: some View {
        ZStack {
            LoadingBackgroundGradient()
            
            VStack(spacing: 40) {
                LoadingAppIconSection(isAnimating: $isAnimating)
                LoadingProgressSection(progress: $progress, message: $message)
                LoadingIndicator(isAnimating: $isAnimating)
            }
            .padding(LoadingConstants.containerPadding)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("App loading screen")
        }
        .onAppear {
            isAnimating = true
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
}

// MARK: - Background

/// Background gradient for loading screen
private struct LoadingBackgroundGradient: View {
    var body: some View {
        LinearGradient(
            colors: [AppConfiguration.Colors.info.opacity(0.1), AppConfiguration.Colors.accent.opacity(0.1)],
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
    
    var body: some View {
        VStack(spacing: 20) {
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
                }
                
                ProgressView(value: progress)
                    .progressViewStyle(LinearProgressViewStyle(tint: AppConfiguration.Colors.info))
                    .scaleEffect(x: 1, y: LoadingConstants.progressBarScale, anchor: .center)
                    .accessibilityLabel("Loading progress")
                    .accessibilityValue("\(Int(progress * 100)) percent complete")
            }
            .padding(.horizontal, LoadingConstants.horizontalPadding)
            
            // Current message
            Text(message)
                .font(.subheadline)
                .foregroundColor(AppConfiguration.Colors.secondaryText)
                .multilineTextAlignment(.center)
                .opacity(0.8)
                .accessibilityLabel("Loading status")
                .accessibilityValue(message)
        }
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
        .accessibilityHidden(true) // Hide from accessibility since it's decorative
    }
}

// MARK: - Preview

#Preview {
    LoadingView(
        progress: .constant(0.6),
        message: .constant("Loading teams...")
    )
}
