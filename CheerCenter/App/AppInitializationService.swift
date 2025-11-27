//
//  AppInitializationService.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation
import os.signpost

/// Service responsible for initializing the app with necessary data
/// Handles preloading of official skills and other startup tasks
@MainActor
class AppInitializationService: ObservableObject {

    // Instruments profiling support
    private static let signpostLog = OSLog(
        subsystem: "com.cheercenter.app", category: .pointsOfInterest)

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
    private func updateProgress(
        _ progress: Double, _ message: String, stepName: String? = nil, details: String? = nil
    ) {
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

        // SAFETY YIELD: Allow the UI run loop to cycle at least once before starting heavy work.
        // This ensures the "Loading..." screen renders immediately, preventing "nil window" errors.
        try? await Task.sleep(for: .milliseconds(100))

        AppLogger.performance("AppInitializationService.initializeApp started.", level: .info)
        os_signpost(.begin, log: Self.signpostLog, name: "AppInitializationService.initializeApp")

        // Start loading official skills in a detached, low-priority task immediately.
        // The app's startup will not wait for this to complete.
        Task.detached(priority: .utility) {
            AppLogger.performance("Starting background skill load task", level: .debug)
            do {
                _ = try await OfficialSkillsData.shared.getAllSkills()
                AppLogger.coreData("Official skills data loaded in the background.", level: .info)
            } catch {
                AppLogger.coreData(
                    "Failed to load official skills in background: \(error.localizedDescription)",
                    level: .warning)
            }
        }

        // Optimize: Removed blocking count operation to speed up startup
        // Most initialization work is already done by PersistenceController

        // Immediate completion
        updateProgress(1.0, "Ready!", stepName: "Complete", details: nil)

        isInitializing = false

        let totalElapsedTime = Date().timeIntervalSince(overallStartTime)
        AppLogger.performance(
            "AppInitializationService.initializeApp finished in \(String(format: "%.2f", totalElapsedTime)) seconds.",
            level: .info)
        os_signpost(.end, log: Self.signpostLog, name: "AppInitializationService.initializeApp")
    }

    // MARK: - Private Methods

    // Note: Preset data creation is automatically handled by PersistenceController
    // during the initial Core Data store loading phase, so no manual creation is needed here.
}
