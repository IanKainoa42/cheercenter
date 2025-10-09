//
//  CheerCenterApp.swift
//  CheerCenter
//
//  Created by Ian Richardson on 9/5/25.
//

import CoreData
import SwiftUI

// MARK: - Test-Aware App Entry Point

/// Main application entry point with test isolation and performance optimization
/// Features:
/// - Test mode detection prevents UI initialization during XCTest runs
/// - Background preloading of essential data for improved responsiveness
/// - Smooth loading experience with progress tracking
@main
struct CheerCenterApp: App {
    // MARK: - Properties
    
    // Lazy initialization: Only create PersistenceController when NOT running tests
    // This prevents Core Data model conflicts between app and test environments
    private var persistenceController: PersistenceController {
        if kIsRunningTests {
            // Should never be called during tests, but provide a safe fallback
            print("⚠️ WARNING: persistenceController accessed during tests!")
            return PersistenceController(inMemory: true, skipInitialization: true)
        }
        return PersistenceController.shared
    }
    
    @State private var isAppReady = false
    @State private var loadingProgress: Double = 0.0
    @State private var loadingMessage = "Starting up..."

    // MARK: - Scene Body
    
    var body: some Scene {
        WindowGroup {
            // Test isolation: Don't initialize UI during XCTest runs
            // This prevents Core Data fetch requests and SwiftUI view initialization
            // that could cause test failures or crashes
            if kIsRunningTests {
                EmptyView()
                    .onAppear {
                        logTestModeStatus()
                    }
            } else {
                Group {
                    if isAppReady {
                        ContentView()
                            .environment(\.managedObjectContext, persistenceController.container.viewContext)
                            .environmentObject(AppStateManager.shared)
                            .onAppear {
#if DEBUG
                                print("App UI appeared at: \(Date())")
#endif
                            }
                    } else {
                        LoadingView(progress: $loadingProgress, message: $loadingMessage)
                            .environment(\.managedObjectContext, persistenceController.container.viewContext)
                            .onAppear {
                                startInitialization()
                            }
                    }
                }
            }
        }
    }
    
    // MARK: - Initialization
    
    /// Starts the app initialization process using the dedicated service
    private func startInitialization() {
        Task {
            await AppInitializationService.shared.performInitialization(
                onProgress: updateLoading,
                onComplete: {
                    await MainActor.run {
                        isAppReady = true
                    }
                }
            )
        }
    }
    
    /// Updates loading progress with smooth animation
    /// - Parameters:
    ///   - progress: Progress value between 0.0 and 1.0
    ///   - message: Current loading message to display
    @MainActor
    private func updateLoading(_ progress: Double, _ message: String) async {
        withAnimation(.easeInOut(duration: Self.loadingAnimationDuration)) {
            loadingProgress = progress
            loadingMessage = message
        }
    }
    
    // MARK: - Constants
    
    private static let loadingAnimationDuration: Double = 0.3
}

// MARK: - Loading View Components

/// Main loading view with progress tracking and smooth animations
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
            .padding(40)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("App loading screen")
        }
        .onAppear {
            isAnimating = true
        }
    }
}

/// Background gradient for loading screen
private struct LoadingBackgroundGradient: View {
    var body: some View {
        LinearGradient(
            colors: [AppColors.info.opacity(0.1), AppColors.accent.opacity(0.1)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
    }
}

/// App icon section with animated scaling
private struct LoadingAppIconSection: View {
    @Binding var isAnimating: Bool
    
    // MARK: - Constants
    private static let iconSize: CGFloat = 80
    private static let iconAnimationDuration: Double = 1.5
    private static let iconAnimation = Animation
        .easeInOut(duration: iconAnimationDuration)
        .repeatForever(autoreverses: true)
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "person.3.fill")
                .font(.system(size: Self.iconSize))
                .foregroundColor(AppColors.info)
                .scaleEffect(isAnimating ? 1.1 : 1.0)
                .animation(Self.iconAnimation, value: isAnimating)
                .accessibilityLabel("CheerCenter app icon")
            
            Text("CheerCenter")
                .font(.largeTitle)
                .fontWeight(.bold)
                .foregroundColor(AppColors.text)
        }
    }
}

/// Progress section with bar and message
private struct LoadingProgressSection: View {
    @Binding var progress: Double
    @Binding var message: String
    
    // MARK: - Constants
    private static let horizontalPadding: CGFloat = 40
    private static let progressBarScale: CGFloat = 2
    
    var body: some View {
        VStack(spacing: 20) {
            // Progress bar
            VStack(spacing: 8) {
                HStack {
                    Text("Loading...")
                        .font(.headline)
                        .foregroundColor(AppColors.text)
                    
                    Spacer()
                    
                    Text("\(Int(progress * 100))%")
                        .font(.subheadline)
                        .foregroundColor(AppColors.secondaryText)
                }
                
                ProgressView(value: progress)
                    .progressViewStyle(LinearProgressViewStyle(tint: AppColors.info))
                    .scaleEffect(x: 1, y: Self.progressBarScale, anchor: .center)
                    .accessibilityLabel("Loading progress")
                    .accessibilityValue("\(Int(progress * 100)) percent complete")
            }
            .padding(.horizontal, Self.horizontalPadding)
            
            // Current message
            Text(message)
                .font(.subheadline)
                .foregroundColor(AppColors.secondaryText)
                .multilineTextAlignment(.center)
                .opacity(0.8)
                .accessibilityLabel("Loading status")
                .accessibilityValue(message)
        }
    }
}

/// Animated loading indicator with three dots
private struct LoadingIndicator: View {
    @Binding var isAnimating: Bool
    
    // MARK: - Constants
    private static let dotCount = 3
    private static let dotSize: CGFloat = 8
    private static let dotSpacing: CGFloat = 8
    private static let animationDuration: Double = 0.6
    private static let animationDelay: Double = 0.2
    
    var body: some View {
        HStack(spacing: Self.dotSpacing) {
            ForEach(0..<3) { index in
                Circle()
                    .fill(AppColors.info)
                    .frame(width: Self.dotSize, height: Self.dotSize)
                    .scaleEffect(isAnimating ? 1.0 : 0.5)
                    .animation(
                        .easeInOut(duration: Self.animationDuration)
                        .repeatForever(autoreverses: true)
                        .delay(Double(index) * Self.animationDelay),
                        value: isAnimating
                    )
            }
        }
        .accessibilityLabel("Loading indicator")
        .accessibilityHidden(true) // Hide from accessibility since it's decorative
    }
}
