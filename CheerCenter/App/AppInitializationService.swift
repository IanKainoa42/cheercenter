//
//  AppInitializationService.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation

/// Service responsible for initializing the app with necessary data
/// Handles preloading of official skills and other startup tasks
@MainActor
class AppInitializationService: ObservableObject {
    
    // MARK: - Progress Update Structure
    
    struct ProgressUpdate {
        let progress: Double
        let message: String
        let stepName: String?
        let details: String?
        let timestamp: Date
    }
    
    // MARK: - Published Properties
    @Published var isInitializing = false
    @Published var initializationProgress: Double = 0.0
    @Published var initializationMessage = ""
    @Published var currentStep: String?
    @Published var stepDetails: String?
    @Published var startTime: Date?
    @Published var completedSteps: [ProgressUpdate] = []
    
    // MARK: - Private Properties
    private let coreDataService: BaseCoreDataService
    private var progressCallback: ((Double, String, String?, String?) -> Void)?
    
    // MARK: - Initialization
    
    init(coreDataService: BaseCoreDataService) {
        self.coreDataService = coreDataService
    }
    
    // MARK: - Public Methods
    
    /// Set callback for progress updates
    func setProgressCallback(_ callback: @escaping (Double, String, String?, String?) -> Void) {
        progressCallback = callback
    }
    
    /// Update progress with detailed information
    private func updateProgress(_ progress: Double, _ message: String, stepName: String? = nil, details: String? = nil) {
        initializationProgress = progress
        initializationMessage = message
        currentStep = stepName
        stepDetails = details
        
        let update = ProgressUpdate(
            progress: progress,
            message: message,
            stepName: stepName,
            details: details,
            timestamp: Date()
        )
        completedSteps.append(update)
        
        progressCallback?(progress, message, stepName, details)
    }
    
    /// Initialize the app with necessary data
    /// This should be called during app startup
    func initializeApp() async {
        guard !isInitializing else { return }
        
        isInitializing = true
        startTime = Date()
        let overallStartTime = Date()
        AppLogger.performance("AppInitializationService.initializeApp started.", level: .info)
        
        // Start loading official skills in a detached, low-priority task immediately.
        // The app's startup will not wait for this to complete.
        Task.detached(priority: .utility) {
            do {
                _ = try await OfficialSkillsData.shared.getAllSkills()
                AppLogger.coreData("Official skills data loaded in the background.", level: .info)
            } catch {
                AppLogger.coreData("Failed to load official skills in background: \(error.localizedDescription)", level: .warning)
            }
        }
        
        // Optimize: Use a lightweight count operation with minimal progress updates
        // Most initialization work is already done by PersistenceController
        do {
            // Use optimized count that doesn't fetch full objects
            // This is fast and doesn't block the main thread significantly
            let teamCount: Int = try await coreDataService.count(entityName: "Team")
            
            // Single progress update with final state
            updateProgress(1.0, "Ready!", stepName: "Complete", details: "Found \(teamCount) team\(teamCount == 1 ? "" : "s")")
            
        } catch {
            let elapsedTime = Date().timeIntervalSince(overallStartTime)
            updateProgress(
                0.95,
                "Initialization completed with warnings",
                stepName: "Warning",
                details: String(format: "Completed in %.1f seconds. \(error.localizedDescription)", elapsedTime)
            )
            AppLogger.coreData("App initialization warning: \(error.localizedDescription)", level: .warning)
        }
        
        isInitializing = false
        
        let totalElapsedTime = Date().timeIntervalSince(overallStartTime)
        AppLogger.performance("AppInitializationService.initializeApp finished in \(String(format: "%.2f", totalElapsedTime)) seconds.", level: .info)
    }
    
    // MARK: - Private Methods
    
    // Note: Preset data creation is automatically handled by PersistenceController
    // during the initial Core Data store loading phase, so no manual creation is needed here.
}
