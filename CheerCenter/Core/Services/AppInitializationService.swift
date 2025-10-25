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
            
            let teams: [Team] = try await coreDataService.fetch(entityName: "Team")
            
            // Step 3: Create preset data if no teams exist
            if teams.isEmpty {
                initializationMessage = "Creating preset data..."
                initializationProgress = 0.8
                
                await createPresetData()
            }
            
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
    
    /// Create preset data for new installations
    private func createPresetData() async {
        do {
            let _ = try await coreDataService.performInBackgroundAndSave { context in
                // Create a sample team
                let team = Team(context: context)
                team.id = UUID()
                team.name = "Sample Team"
                team.level = 1
                team.division = "Small Coed"
                
                // Create a sample routine
                let routine = Routine(context: context)
                routine.id = UUID()
                routine.createdDate = Date()
                routine.team = team
                
                // Create a sample athlete
                let athlete = Athlete(context: context)
                athlete.id = UUID()
                athlete.name = "Sample Athlete"
                athlete.team = team
                
                // Create a sample stunt group
                let stuntGroup = StuntGroup(context: context)
                stuntGroup.id = UUID()
                stuntGroup.name = "Sample Stunt Group"
                stuntGroup.team = team
                
                // Add athlete to stunt group as flyer
                stuntGroup.flyer = athlete
                
                return team
            }
        } catch {
            print("Failed to create preset data: \(error)")
        }
    }
}
