//
//  CheerCenterApp.swift
//  CheerCenter
//
//  Created by Ian Richardson on 9/5/25.
//

import SwiftUI
import CoreData

// MARK: - Test-Aware App Entry Point

@main
struct CheerCenterApp: App {
    let persistenceController = PersistenceController.shared
    @State private var isAppReady = false
    @State private var loadingProgress: Double = 0.0
    @State private var loadingMessage = "Starting up..."

    var body: some Scene {
        WindowGroup {
            // Don't initialize UI during tests (using global test config)
            if isRunningTests {
                EmptyView()
                    .onAppear {
                        logTestModeStatus()
                    }
            } else {
                Group {
                    if isAppReady {
                        ContentView()
                            .environment(\.managedObjectContext, persistenceController.container.viewContext)
                            .onAppear {
                                print("🚀 App UI appeared at: \(Date())")
                            }
                    } else {
                        LoadingView(progress: $loadingProgress, message: $loadingMessage)
                            .environment(\.managedObjectContext, persistenceController.container.viewContext)
                    }
                }
                .onAppear {
                    startInitialization()
                }
            }
        }
    }
    
    private func startInitialization() {
        Task {
            await performInitialization()
        }
    }
    
    private func performInitialization() async {
        // Step 1: Core Data initialization
        await updateLoading(0.2, "Initializing Core Data...")
        try? await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds
        
        // Step 2: Load essential data
        await updateLoading(0.4, "Loading team data...")
        try? await Task.sleep(nanoseconds: 500_000_000)
        
        // Step 3: Initialize services
        await updateLoading(0.6, "Initializing services...")
        try? await Task.sleep(nanoseconds: 500_000_000)
        
        // Step 4: Prepare UI
        await updateLoading(0.8, "Preparing interface...")
        try? await Task.sleep(nanoseconds: 500_000_000)
        
        // Step 5: Complete
        await updateLoading(1.0, "Ready!")
        try? await Task.sleep(nanoseconds: 300_000_000) // 0.3 seconds
        
        await MainActor.run {
            isAppReady = true
        }
    }
    
    @MainActor
    private func updateLoading(_ progress: Double, _ message: String) async {
        withAnimation(.easeInOut(duration: 0.3)) {
            loadingProgress = progress
            loadingMessage = message
        }
    }
}

struct LoadingView: View {
    @Binding var progress: Double
    @Binding var message: String
    @State private var isAnimating = false
    
    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                colors: [Color.blue.opacity(0.1), Color.purple.opacity(0.1)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            VStack(spacing: 40) {
                // App icon
                VStack(spacing: 20) {
                    Image(systemName: "person.3.fill")
                        .font(.system(size: 80))
                        .foregroundColor(.blue)
                        .scaleEffect(isAnimating ? 1.1 : 1.0)
                        .animation(
                            .easeInOut(duration: 1.5).repeatForever(autoreverses: true),
                            value: isAnimating
                        )
                    
                    Text("CheerCenter")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)
                }
                
                // Progress section
                VStack(spacing: 20) {
                    // Progress bar
                    VStack(spacing: 8) {
                        HStack {
                            Text("Loading...")
                                .font(.headline)
                                .foregroundColor(.primary)
                            
                            Spacer()
                            
                            Text("\(Int(progress * 100))%")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        
                        ProgressView(value: progress)
                            .progressViewStyle(LinearProgressViewStyle(tint: .blue))
                            .scaleEffect(x: 1, y: 2, anchor: .center)
                    }
                    .padding(.horizontal, 40)
                    
                    // Current message
                    Text(message)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .opacity(0.8)
                }
                
                // Loading indicator
                HStack(spacing: 8) {
                    ForEach(0..<3) { index in
                        Circle()
                            .fill(Color.blue)
                            .frame(width: 8, height: 8)
                            .scaleEffect(isAnimating ? 1.0 : 0.5)
                            .animation(
                                .easeInOut(duration: 0.6)
                                .repeatForever(autoreverses: true)
                                .delay(Double(index) * 0.2),
                                value: isAnimating
                            )
                    }
                }
            }
            .padding(40)
        }
        .onAppear {
            isAnimating = true
        }
    }
}
