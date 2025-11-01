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
        updateProgress(0.8, "Starting initialization...")
        
        // Start loading official skills in a detached, low-priority task.
        // The app's startup will not wait for this to complete.
        Task.detached(priority: .utility) {
            do {
                _ = try await OfficialSkillsData.shared.getAllSkills()
                Logger.coreData("Official skills data loaded in the background.", level: .info)
            } catch {
                Logger.coreData("Failed to load official skills in background: \(error.localizedDescription)", level: .warning)
            }
        }
        
        let startTime = Date()
        
        do {
            updateProgress(0.85, "Initializing Core Data...", stepName: "Core Data Setup")
            
            let teamCount: Int = try await coreDataService.count(entityName: "Team")
            
            updateProgress(0.9, "Data loaded", stepName: "Data Loading", details: "Found \(teamCount) teams.")
            
            // Step 5: Complete initialization
            let elapsedTime = Date().timeIntervalSince(startTime)
            updateProgress(0.95, "Finalizing setup...", stepName: "Finalization")
            
            updateProgress(1.0, "Ready!", stepName: "Complete", details: String(format: "Initialized in %.1f seconds", elapsedTime))
            
        } catch {
            let elapsedTime = Date().timeIntervalSince(startTime)
            updateProgress(
                initializationProgress,
                "Initialization failed: \(error.localizedDescription)",
                stepName: "Error",
                details: String(format: "Failed after %.1f seconds", elapsedTime)
            )
            print("App initialization error: \(error)")
        }
        
        isInitializing = false
    }
    
    // MARK: - Private Methods
    
    // Note: Preset data creation is automatically handled by PersistenceController
    // during the initial Core Data store loading phase, so no manual creation is needed here.
}

