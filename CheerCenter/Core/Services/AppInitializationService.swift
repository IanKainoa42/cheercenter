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
    
    // MARK: - Published Properties
    @Published var isInitializing = false
    @Published var initializationProgress: Double = 0.0
    @Published var initializationMessage = ""
    
    // MARK: - Private Properties
    private let coreDataService: BaseCoreDataService
    
    // MARK: - Initialization
    
    init(coreDataService: BaseCoreDataService) {
        self.coreDataService = coreDataService
    }
    
    // MARK: - Public Methods
    
    /// Initialize the app with necessary data
    /// This should be called during app startup
    func initializeApp() async {
        guard !isInitializing else { return }
        
        isInitializing = true
        initializationProgress = 0.0
        initializationMessage = "Initializing app..."
        
        do {
            // Step 1: Preload official skills
            initializationMessage = "Loading official skills..."
            initializationProgress = 0.3
            
            let _ = try await OfficialSkillsData.shared.getAllSkills()
            
            // Step 2: Check for existing teams
            initializationMessage = "Checking team data..."
            initializationProgress = 0.6
            
            let _: [Team] = try await coreDataService.fetch(entityName: "Team")
            
            // Step 3: Preset data creation is handled automatically by PersistenceController
            // No need to manually create preset data here as it's done during Core Data initialization
            initializationMessage = "Finalizing..."
            initializationProgress = 0.8
            
            // Step 4: Complete initialization
            initializationMessage = "Initialization complete"
            initializationProgress = 1.0
            
            // Small delay to show completion message
            try await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds
            
        } catch {
            initializationMessage = "Initialization failed: \(error.localizedDescription)"
            print("App initialization error: \(error)")
        }
        
        isInitializing = false
    }
    
    // MARK: - Private Methods
    
    // Note: Preset data creation is automatically handled by PersistenceController
    // during the initial Core Data store loading phase, so no manual creation is needed here.
}

