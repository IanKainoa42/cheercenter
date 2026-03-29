// swiftlint:disable force_try force_unwrapping force_cast
import CoreData
import XCTest
@testable import CheerCenter

/// Shared Core Data stack for tests that provides complete isolation from the main app
///
/// **Test Isolation Strategy:**
/// 1. Uses a separate in-memory persistent store (never touches disk)
/// 2. Loads the Core Data model independently from the main app
/// 3. Main app's PersistenceController is prevented from initializing during tests
/// 4. All tests use this shared stack to ensure consistent test data management
///
/// **Usage:**
/// ```swift
/// let context = SharedTestCoreDataStack.shared.managedObjectContext
/// let team = SharedTestCoreDataStack.shared.createTestTeam(name: "Test Team")
/// ```
class SharedTestCoreDataStack {
    static let shared = SharedTestCoreDataStack()
    
    lazy var persistentContainer: NSPersistentContainer = {
        #if DEBUG
        print("🧪 SharedTestCoreDataStack: Initializing test Core Data stack")
        #endif
        
        // Verify we're running in test mode
        assert(TestConfig.kIsRunningTests, "SharedTestCoreDataStack should only be used during tests!")
        
        // Create a completely isolated Core Data stack for tests
        // Use the main bundle's Core Data model since test bundle doesn't include it
        guard let modelURL = Bundle.main.url(forResource: "CheerCenter", withExtension: "momd") else {
            fatalError("Could not find CheerCenter.xcdatamodeld in main bundle")
        }
        
        guard let model = NSManagedObjectModel(contentsOf: modelURL) else {
            fatalError("Could not load Core Data model from main bundle")
        }
        
        // Use a unique name to ensure complete separation from main app
        let container = NSPersistentContainer(name: "TestCheerCenter", managedObjectModel: model)
        
        // Configure in-memory store for fast, isolated testing
        let description = NSPersistentStoreDescription()
        description.type = NSInMemoryStoreType
        description.url = URL(fileURLWithPath: "/dev/null")
        description.shouldInferMappingModelAutomatically = true
        description.shouldMigrateStoreAutomatically = true
        container.persistentStoreDescriptions = [description]

        // Load the persistent store
        var loadError: Error?
        container.loadPersistentStores { storeDescription, error in
            if let error = error as NSError? {
                #if DEBUG
                print("❌ Failed to load test Core Data stack: \(error), \(error.userInfo)")
                #endif
                loadError = error
            } else {
                #if DEBUG
                print("✅ Test Core Data stack loaded successfully")
                print("   Store: \(storeDescription.type)")
                print("   URL: \(storeDescription.url?.absoluteString ?? "N/A")")
                #endif
            }
        }
        
        if let loadError = loadError {
            fatalError("Unresolved error loading test Core Data stack: \(loadError)")
        }
        
        // Ensure the view context is properly configured
        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        
        // Set a unique name for debugging
        container.viewContext.name = "TestViewContext"
        
        #if DEBUG
        print("✅ Test Core Data context configured: \(container.viewContext.name ?? "unnamed")")
        #endif
        
        return container
    }()
    
    var managedObjectContext: NSManagedObjectContext {
        persistentContainer.viewContext
    }
    
    private init() {}
    
    func clearAllData() throws {
        // Rollback any pending changes from previous test (don't try to save them)
        if managedObjectContext.hasChanges {
            print("⚠️ Warning: Unsaved changes detected in clearAllData, rolling back")
            managedObjectContext.rollback()
        }
        
        // Delete objects in reverse dependency order to avoid constraint violations
        // Order: Performances -> Skills -> Sections -> Routines -> Athletes -> Teams -> PracticeSessions -> StuntGroups -> Competition related
        let entityNames = [
            "RunThruMistake", "RunThru",
            "SkillPerformance", "Skill", "Section", "Routine", "Athlete",
            "Team", "PracticeSession", "StuntGroup", "SkillCategory",
            "Competition", "ScoreSheet", "CompetitionDeduction",
        ]
        
        for entityName in entityNames {
            let fetchRequest = NSFetchRequest<NSManagedObject>(entityName: entityName)
            fetchRequest.includesPropertyValues = false  // Only fetch object IDs for efficiency
            fetchRequest.includesSubentities = false
            
            do {
                // Fetch all objects first (convert to array to avoid mutation during enumeration)
                let objects = try managedObjectContext.fetch(fetchRequest)
                
                // Delete each object
                for object in objects {
                    // Ensure object is valid before deletion
                    guard !object.isDeleted && object.managedObjectContext != nil else {
                        continue
                    }
                    managedObjectContext.delete(object)
                }
            } catch {
                print("⚠️ Failed to fetch \(entityName) for deletion: \(error)")
            }
        }
        
        // Process pending changes before saving to ensure all deletions are processed
        managedObjectContext.processPendingChanges()
        
        // Save deletions if there are any changes
        if managedObjectContext.hasChanges {
            do {
                try managedObjectContext.save()
            } catch {
                print("⚠️ Failed to save deletions: \(error)")
                // Reset to clear the failed save and recover
                managedObjectContext.reset()
                throw error
            }
        }
        
        // Reset context AFTER processing notifications to release all cached objects
        managedObjectContext.reset()
    }
    
    
    // MARK: - Test Data Creation Helpers
    
    /// Create a test team with all required fields
    func createTestTeam(name: String = "Test Team", level: Int16 = 1) -> Team {
        guard let team = NSEntityDescription.insertNewObject(forEntityName: "Team", into: managedObjectContext) as? Team else {
            fatalError("Failed to create Team object in test setup")
        }
        team.id = UUID()
        team.name = name
        team.level = level
        team.createdDate = Date()
        team.division = "Premier"
        team.sizeClass = "Large"
        team.tier = "Elite"
        return team
    }
    
    /// Create a test routine with all required fields
    func createTestRoutine(team: Team) -> Routine {
        guard let routine = NSEntityDescription.insertNewObject(forEntityName: "Routine", into: managedObjectContext) as? Routine else {
            fatalError("Failed to create Routine object in test setup")
        }
        routine.id = UUID()
        routine.createdDate = Date()
        routine.team = team
        team.routine = routine
        return routine
    }
    
    /// Create a test athlete with all required fields
    func createTestAthlete(name: String = "Test Athlete", team: Team) -> Athlete {
        guard let athlete = NSEntityDescription.insertNewObject(forEntityName: "Athlete", into: managedObjectContext) as? Athlete else {
            fatalError("Failed to create Athlete object in test setup")
        }
        athlete.id = UUID()
        athlete.name = name
        athlete.team = team
        return athlete
    }
    
    /// Create a test skill with all required fields
    func createTestSkill(name: String = "Test Skill", routine: Routine, sectionOrder: Int16 = 1) -> Skill {
        guard let skill = NSEntityDescription.insertNewObject(forEntityName: "Skill", into: managedObjectContext) as? Skill else {
            fatalError("Failed to create Skill object in test setup")
        }
        skill.id = UUID()
        skill.name = name
        skill.difficulty = "Level Appropriate"
        skill.sectionOrder = sectionOrder
        skill.sectionName = "Tumbling"
        skill.isSequence = false
        skill.isSpecialized = false
        skill.routine = routine
        return skill
    }
    
    /// Create a test section with all required fields
    func createTestSection(name: String = "Test Section", routine: Routine, order: Int16 = 1) -> Section {
        let section = NSEntityDescription.insertNewObject(forEntityName: "Section", into: managedObjectContext) as! Section
        section.id = UUID()
        section.name = name
        section.order = order
        section.routine = routine
        return section
    }
    
    /// Create a test stunt group with all required fields
    func createTestStuntGroup(name: String = "Test Stunt Group", team: Team) -> StuntGroup {
        let group = StuntGroup(context: managedObjectContext)
        group.id = UUID()
        group.name = name
        group.team = team
        group.createdDate = Date()
        return group
    }
}
