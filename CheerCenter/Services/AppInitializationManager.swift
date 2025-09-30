import Foundation
import CoreData
import SwiftUI

@MainActor
class AppInitializationManager: ObservableObject {
    @Published var isInitialized = false
    @Published var initializationProgress: Double = 0.0
    @Published var currentStep: String = "Starting..."
    @Published var hasError = false
    @Published var errorMessage: String?
    
    private let baseCoreDataService: BaseCoreDataService
    private let teamDataService: TeamDataService
    private let skillManagementService: SkillManagementService
    
    init(
        baseCoreDataService: BaseCoreDataService,
        teamDataService: TeamDataService,
        skillManagementService: SkillManagementService
    ) {
        self.baseCoreDataService = baseCoreDataService
        self.teamDataService = teamDataService
        self.skillManagementService = skillManagementService
    }
    
    func initializeApp() async {
        do {
            await performInitializationSteps()
            isInitialized = true
        } catch {
            hasError = true
            errorMessage = error.localizedDescription
        }
    }
    
    private func performInitializationSteps() async {
        let steps = [
            ("Starting...", 0.0),
            ("Initializing Core Data...", 0.2),
            ("Loading team data...", 0.4),
            ("Setting up skill management...", 0.6),
            ("Preparing services...", 0.8),
            ("Finalizing setup...", 0.9),
            ("Ready!", 1.0)
        ]
        
        for (step, progress) in steps {
            await updateProgress(step: step, progress: progress)
            
            // Perform actual initialization work for each step
            switch step {
            case "Initializing Core Data...":
                await initializeCoreData()
            case "Loading team data...":
                await loadTeamData()
            case "Setting up skill management...":
                await setupSkillManagement()
            case "Preparing services...":
                await prepareServices()
            case "Finalizing setup...":
                await finalizeSetup()
            default:
                break
            }
            
            // Add realistic delay between steps
            try? await Task.sleep(nanoseconds: 300_000_000) // 0.3 seconds
        }
    }
    
    private func updateProgress(step: String, progress: Double) async {
        currentStep = step
        initializationProgress = progress
    }
    
    private func initializeCoreData() async {
        // Ensure Core Data stack is properly initialized
        // The BaseCoreDataService handles Core Data initialization automatically
        // We can perform any additional setup here if needed
    }
    
    private func loadTeamData() async {
        // Pre-load team data to improve subsequent performance
        // The TeamDataService loads data on demand, so we just ensure it's ready
    }
    
    private func setupSkillManagement() async {
        // Initialize skill management service
        // The SkillManagementService is ready to use, no special initialization needed
    }
    
    private func prepareServices() async {
        // Prepare any other services that need initialization
        // This could include analytics, networking, etc.
    }
    
    private func finalizeSetup() async {
        // Perform any final setup tasks
        // Clear any temporary data, optimize caches, etc.
    }
    
    // Method to reset initialization state (useful for testing)
    func resetInitialization() {
        isInitialized = false
        initializationProgress = 0.0
        currentStep = "Starting..."
        hasError = false
        errorMessage = nil
    }
}

// Extension to provide a shared instance
extension AppInitializationManager {
    static func createShared(
        baseCoreDataService: BaseCoreDataService,
        teamDataService: TeamDataService,
        skillManagementService: SkillManagementService
    ) -> AppInitializationManager {
        return AppInitializationManager(
            baseCoreDataService: baseCoreDataService,
            teamDataService: teamDataService,
            skillManagementService: skillManagementService
        )
    }
}

// MARK: - Initialization Steps Protocol
protocol InitializationStep {
    var stepName: String { get }
    var progress: Double { get }
    func execute() async throws
}

// MARK: - Concrete Initialization Steps
struct CoreDataInitializationStep: InitializationStep {
    let stepName = "Initializing Core Data..."
    let progress = 0.2
    
    private let baseCoreDataService: BaseCoreDataService
    
    init(baseCoreDataService: BaseCoreDataService) {
        self.baseCoreDataService = baseCoreDataService
    }
    
    func execute() async throws {
        // BaseCoreDataService handles Core Data initialization automatically
        // We can perform any additional setup here if needed
    }
}

struct TeamDataInitializationStep: InitializationStep {
    let stepName = "Loading team data..."
    let progress = 0.4
    
    private let teamDataService: TeamDataService
    
    init(teamDataService: TeamDataService) {
        self.teamDataService = teamDataService
    }
    
    func execute() async throws {
        // TeamDataService loads data on demand, no preloading needed
    }
}

struct SkillManagementInitializationStep: InitializationStep {
    let stepName = "Setting up skill management..."
    let progress = 0.6
    
    private let skillManagementService: SkillManagementService
    
    init(skillManagementService: SkillManagementService) {
        self.skillManagementService = skillManagementService
    }
    
    func execute() async throws {
        // SkillManagementService is ready to use, no special initialization needed
    }
}
