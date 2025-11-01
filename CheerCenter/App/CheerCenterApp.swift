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
    @State private var persistenceController: PersistenceController?
    
    @State private var isAppReady = false
    @State private var loadingProgress: Double = 0.0
    @State private var loadingMessage = "Starting up..."
    @State private var loadingStepName: String?
    @State private var loadingStepDetails: String?
    @State private var loadingStartTime: Date?
    
    @State private var isCoreDataReady = false
    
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
                    if isAppReady && isCoreDataReady, let persistenceController = persistenceController {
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
                        LoadingView(
                            progress: $loadingProgress,
                            message: $loadingMessage,
                            stepName: $loadingStepName,
                            stepDetails: $loadingStepDetails,
                            startTime: $loadingStartTime
                        )
                            .onAppear {
                                loadingStartTime = Date()
                                setupProgressNotificationObserver()
                                initializeCoreData()
                            }
                    }
                }
            }
        }
    }
    
    private func setupProgressNotificationObserver() {
        Task {
            for await notification in NotificationCenter.default.notifications(named: .dataSeedingProgress) {
                guard let userInfo = notification.userInfo,
                      let progress = userInfo["progress"] as? Double,
                      let message = userInfo["message"] as? String else {
                    continue
                }
                
                // This is already on the main actor because CheerCenterApp is @MainActor
                self.loadingProgress = progress
                self.loadingMessage = message
                self.loadingStepName = userInfo["stepName"] as? String
                self.loadingStepDetails = userInfo["details"] as? String
            }
        }
    }
    
    // MARK: - Initialization
    
    private func initializeCoreData() {
        Task.detached(priority: .high) {
            _ = PersistenceController(inMemory: false) {
                Task { @MainActor in
                    self.persistenceController = PersistenceController.shared
                    self.isCoreDataReady = true
                    self.startInitialization()
                }
            }
        }
    }
    
    /// Starts the app initialization process using the dedicated service
    private func startInitialization() {
        guard let persistenceController = persistenceController else {
            // Handle error: PersistenceController not available
            return
        }
        
        Task {
            let coreDataService = BaseCoreDataService(context: persistenceController.container.viewContext)
            let initializationService = AppInitializationService(coreDataService: coreDataService)
            
            // Connect progress updates to UI
            // Note: No need for [weak self] since structs don't have reference cycles
            initializationService.setProgressCallback { progress, message, stepName, details in
                Task { @MainActor in
                    self.updateLoading(progress, message, stepName, details)
                }
            }
            
            // Observe published properties as well for reactive updates
            let progressTask = Task { @MainActor in
                for await _ in initializationService.$initializationProgress.values {
                    self.updateLoading(
                        initializationService.initializationProgress,
                        initializationService.initializationMessage,
                        initializationService.currentStep,
                        initializationService.stepDetails
                    )
                }
            }
            
            await initializationService.initializeApp()
            progressTask.cancel()
            
            await MainActor.run {
                isAppReady = true
            }
        }
    }
    
    /// Updates loading progress with smooth animation
    /// - Parameters:
    ///   - progress: Progress value between 0.0 and 1.0
    ///   - message: Current loading message to display
    ///   - stepName: Optional name of the current step
    ///   - details: Optional details about the current step
    @MainActor
    private func updateLoading(_ progress: Double, _ message: String, _ stepName: String?, _ details: String?) {
        withAnimation(.easeInOut(duration: Self.loadingAnimationDuration)) {
            loadingProgress = progress
            loadingMessage = message
            loadingStepName = stepName
            loadingStepDetails = details
        }
    }
    
    // MARK: - Constants
    
    private static let loadingAnimationDuration: Double = 0.3
}
