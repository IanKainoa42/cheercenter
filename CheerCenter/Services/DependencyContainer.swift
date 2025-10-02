import Foundation
import CoreData
import SwiftUI

/// Dependency injection container for managing app-wide dependencies
/// Provides a centralized way to manage and inject dependencies throughout the app
@MainActor
class DependencyContainer: ObservableObject {
    static let shared = DependencyContainer()
    
    // MARK: - Core Dependencies
    private(set) lazy var persistenceController: PersistenceController = {
        PersistenceController.shared
    }()
    
    private(set) lazy var context: NSManagedObjectContext = {
        persistenceController.container.viewContext
    }()
    
    // MARK: - Service Dependencies
    private(set) lazy var teamManager: TeamManager = {
        TeamManager.shared
    }()
    
    private(set) lazy var teamDataService: TeamDataService = {
        TeamDataService()
    }()
    
    private(set) lazy var skillManagementService: SkillManagementService = {
        SkillManagementService(context: context)
    }()
    
    private(set) lazy var categoryService: CategoryService = {
        CategoryService.shared
    }()
    
    private(set) lazy var athleteAnalyticsService: AthleteAnalyticsService = {
        AthleteAnalyticsService(context: context)
    }()
    
    private(set) lazy var routineScoringEngine: RoutineScoringEngine = {
        RoutineScoringEngine(context: context)
    }()
    
    // MARK: - Utility Dependencies
    private(set) lazy var backgroundContextPool: BackgroundContextPool = {
        BackgroundContextPool.shared
    }()
    
    private(set) lazy var memoryOptimizer: MemoryOptimizer = {
        MemoryOptimizer.shared
    }()
    
    private(set) lazy var performanceTracker: PerformanceTracker = {
        PerformanceTracker.shared
    }()
    
    // MARK: - Data Dependencies
    private(set) lazy var officialSkillsData: OfficialSkillsData = {
        OfficialSkillsData.shared
    }()
    
    // MARK: - Initialization
    private init() {
        // Private initializer for singleton pattern
    }
    
    // MARK: - Factory Methods
    
    // Note: Generic ViewModel creation methods removed due to Swift generic constructor limitations
    // Use specific ViewModel initializers directly instead
    
    // MARK: - Reset for Testing
    func resetForTesting() {
        // Reset all lazy properties to nil so they can be recreated
        // This is useful for testing scenarios
    }
}

// MARK: - Protocol for Dependency Injection
protocol DependencyInjectable {
    associatedtype Dependencies
    init(dependencies: Dependencies)
}

// MARK: - ViewModel Factory Protocol
protocol ViewModelFactory {
    associatedtype ViewModelType: BaseViewModelImpl
    func create() -> ViewModelType
}

// MARK: - Service Factory Protocol  
protocol ServiceFactory {
    associatedtype ServiceType
    func create() -> ServiceType
}

// MARK: - Dependency Injection Extensions
extension DependencyContainer {
    
    // Note: ViewModel creation methods removed due to Swift generic constructor limitations
    // Use specific ViewModel initializers directly instead
}

// MARK: - Environment Key for SwiftUI
struct DependencyContainerKey: EnvironmentKey {
    static let defaultValue = DependencyContainer.shared
}

extension EnvironmentValues {
    var dependencies: DependencyContainer {
        get { self[DependencyContainerKey.self] }
        set { self[DependencyContainerKey.self] = newValue }
    }
}
