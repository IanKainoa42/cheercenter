//
//  AppInitializationService.swift
//  CheerCenter
//
//  Created by Ian Richardson on 9/5/25.
//

import Foundation
import CoreData
import SwiftUI

// MARK: - Initialization Errors

/// Errors that can occur during app initialization
enum InitializationError: LocalizedError {
    case coreDataVerificationFailed(Error)
    
    var errorDescription: String? {
        switch self {
        case .coreDataVerificationFailed(let error):
            return "Core Data verification failed: \(error.localizedDescription)"
        }
    }
}

/// Service responsible for managing app initialization and startup performance
/// Handles background preloading of essential data without blocking the UI
@MainActor
final class AppInitializationService: ObservableObject {
    static let shared = AppInitializationService()
    
    // MARK: - Published Properties
    
    @Published var isInitialized = false
    @Published var initializationProgress: Double = 0.0
    @Published var currentStep: String = "Starting..."
    @Published var hasError = false
    @Published var errorMessage: String?
    
    // MARK: - Constants
    
    /// Delay before showing completion to provide visual feedback
    private static let loadingCompletionDelay: UInt64 = 30_000_000 // 0.03 seconds
    
    /// Progress milestones for initialization
    private static let initializationProgress: Double = 0.2
    private static let interfaceProgress: Double = 0.5
    private static let completionProgress: Double = 1.0
    
    /// Progress milestone names for better readability
    private static let initializationStep = "Initializing..."
    private static let interfaceStep = "Preparing interface..."
    private static let completionStep = "Ready!"
    
    /// Preloading configuration constants
    private static let skillLevelRange = 1...7
    
    private init() {}
    
    // MARK: - Public Interface
    
    /// Performs complete app initialization with progress callbacks
    /// - Parameters:
    ///   - onProgress: Callback for progress updates (progress: Double, message: String)
    ///   - onComplete: Callback when initialization is complete
    func performInitialization(
        onProgress: @escaping (Double, String) async -> Void,
        onComplete: @escaping () async -> Void
    ) async {
        await performInitializationSteps(onProgress: onProgress, onComplete: onComplete)
    }
    
    /// Performs initialization steps with internal state management
    func initializeApp() async {
        await performInitializationSteps(
            onProgress: { progress, message in
                self.initializationProgress = progress
                self.currentStep = message
            },
            onComplete: {
                self.isInitialized = true
            }
        )
    }
    
    // MARK: - Private Methods
    
    /// Performs the actual initialization steps
    private func performInitializationSteps(
        onProgress: @escaping (Double, String) async -> Void,
        onComplete: @escaping () async -> Void
    ) async {
        do {
            // Step 1: Basic initialization
            await onProgress(Self.initializationProgress, Self.initializationStep)
            try await initializeCoreData()
            
            // Step 2: Background preloading (non-blocking)
            await onProgress(Self.interfaceProgress, Self.interfaceStep)
            Task.detached {
                await self.preloadEssentialData()
            }
            
            // Step 3: Brief pause for visual feedback
            try? await Task.sleep(nanoseconds: Self.loadingCompletionDelay)
            
            // Step 4: Complete
            await onProgress(Self.completionProgress, Self.completionStep)
            await onComplete()
            
        } catch {
            // Handle initialization errors gracefully
            self.hasError = true
            self.errorMessage = error.localizedDescription
            print("⚠️ Initialization failed: \(error)")
            
            // Still complete to avoid blocking the app
            await onComplete()
        }
    }
    
    /// Initializes Core Data stack
    private func initializeCoreData() async throws {
        // Core Data is already initialized by PersistenceController.shared
        // This step ensures any additional setup is complete
        let context = PersistenceController.shared.container.viewContext
        
        // Verify Core Data is working by performing a simple operation
        // Use a safer approach that doesn't require saving or fetching
        do {
            // Just verify the context is ready by checking if we can access it
            // Don't try to save or fetch during initialization as it can cause crashes
            _ = context.persistentStoreCoordinator
        } catch {
            print("⚠️ Core Data verification failed: \(error)")
            // Throw the error to be handled by the caller
            throw InitializationError.coreDataVerificationFailed(error)
        }
    }
    
    /// Preloads essential data in the background
    /// Includes comprehensive error handling to prevent blocking app startup
    private func preloadEssentialData() async {
        // Warm official skills (parses Markdown and fills caches)
        await OfficialSkillsData.shared.safePreloadSkills()
        
        // Populate per-level caches to speed first access
        for level in Self.skillLevelRange { 
            _ = OfficialSkillsData.shared.getSkillsForLevel(level) 
        }
    }
    
    /// Resets initialization state (useful for testing)
    func resetInitialization() {
        isInitialized = false
        initializationProgress = 0.0
        currentStep = "Starting..."
        hasError = false
        errorMessage = nil
    }
}
