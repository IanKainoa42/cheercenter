//
//  CheerCenterApp.swift
//  CheerCenter
//
//  Created by Ian Richardson on 9/5/25.
//

import CoreData
import SwiftUI
import Foundation

// MARK: - Test-Aware App Entry Point

/// Main application entry point with test isolation and performance optimization
/// Features:
/// - Test mode detection prevents UI initialization during XCTest runs
/// - Background preloading of essential data for improved responsiveness
/// - Smooth loading experience with progress tracking
@MainActor
@main
struct CheerCenterApp: App {
    // MARK: - Properties
    
    // Lazy initialization: Only create PersistenceController when NOT running tests
    // This prevents Core Data model conflicts between app and test environments
    private var persistenceController: PersistenceController {
        if TestConfig.kIsRunningTests {
            // Should never be called during tests, but provide a safe fallback
            print("⚠️ WARNING: persistenceController accessed during tests!")
            return PersistenceController(inMemory: true, skipInitialization: true)
        }
        return PersistenceController.shared
    }
    
    @State private var isAppReady = false
    @State private var loadingProgress: Double = 0.0
    @State private var loadingMessage = "Starting up..."
    
    @StateObject private var appStateManager = AppStateManager()
    
    // Initialize constraint prevention manager
    private let constraintPreventionManager = ConstraintPreventionManager.shared

    // MARK: - Scene Body
    
    var body: some Scene {
        WindowGroup {
            // Test isolation: Don't initialize UI during XCTest runs
            // This prevents Core Data fetch requests and SwiftUI view initialization
            // that could cause test failures or crashes
            if TestConfig.kIsRunningTests {
                EmptyView()
                    .onAppear {
                        TestConfig.logTestModeStatus()
                    }
            } else {
                Group {
                    if isAppReady {
                        ContentView()
                            .environment(\.managedObjectContext, persistenceController.container.viewContext)
                            .environmentObject(appStateManager)
                            // .fixNavigationBarConstraints()    // TEMPORARILY REMOVED: Freeze investigation
                            // .fixToolbarConstraints()          // TEMPORARILY REMOVED: Freeze investigation
                            .onAppear {
#if DEBUG
                                print("App UI appeared at: \(Date())")
                                // DEBUG: One-time delayed placeholder after launch to avoid main-thread freeze
                                struct Static {
                                    static var didRunFixes = false
                                }
                                if !Static.didRunFixes {
                                    Static.didRunFixes = true
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                                        // Intentionally not applying global constraint fixes here to avoid launch stalls
                                        print("[DEBUG] Skipping global constraint fixes at launch (temporary).")
                                    }
                                }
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
            let coreDataService = BaseCoreDataService(context: persistenceController.container.viewContext)
            let initializationService = AppInitializationService(coreDataService: coreDataService)
            
            await initializationService.initializeApp()
            
            await MainActor.run {
                isAppReady = true
            }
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
