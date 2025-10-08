import CoreData
import XCTest
@testable import CheerCenter

class SharedTestCoreDataStack {
    static let shared = SharedTestCoreDataStack()
    
    lazy var persistentContainer: NSPersistentContainer = {
        let container = NSPersistentContainer(name: "CheerCenter")
        let description = NSPersistentStoreDescription()
        description.type = NSInMemoryStoreType
        container.persistentStoreDescriptions = [description]

        container.loadPersistentStores { _, error in
            if let error = error as NSError? {
                fatalError("Unresolved error \(error), \(error.userInfo)")
            }
        }
        return container
    }()
    
    var managedObjectContext: NSManagedObjectContext {
        return persistentContainer.viewContext
    }
    
    private init() {}
    
    func clearAllData() throws {
        // Delete objects in reverse dependency order to avoid constraint violations
        // Delete in order: Skills -> Sections -> Routines -> Athletes -> Teams -> PracticeSessions -> StuntGroups -> Categories
        
        let entityNames = ["Skill", "Section", "Routine", "Athlete", "Team", "PracticeSession", "StuntGroup", "Category"]
        
        for entityName in entityNames {
            let fetchRequest = NSFetchRequest<NSManagedObject>(entityName: entityName)
            let objects = try managedObjectContext.fetch(fetchRequest)
            for object in objects {
                managedObjectContext.delete(object)
            }
        }
        
        try managedObjectContext.save()
    }
    
    // MARK: - Test Data Creation Helpers
    
    /// Create a test team with all required fields
    func createTestTeam(name: String = "Test Team", level: Int16 = 1) -> Team {
        let team = NSEntityDescription.insertNewObject(forEntityName: "Team", into: managedObjectContext) as! Team
        team.id = UUID()
        team.name = name
        team.level = level
        team.createdDate = Date()
        team.ageCategory = "Senior"
        team.ageDivision = "Open"
        team.division = "Premier"
        team.sizeClass = "Large"
        team.tier = "Elite"
        return team
    }
    
    /// Create a test routine with all required fields
    func createTestRoutine(team: Team) -> Routine {
        let routine = NSEntityDescription.insertNewObject(forEntityName: "Routine", into: managedObjectContext) as! Routine
        routine.id = UUID()
        routine.createdDate = Date()
        routine.team = team
        team.routine = routine
        return routine
    }
    
    /// Create a test athlete with all required fields
    func createTestAthlete(name: String = "Test Athlete", team: Team) -> Athlete {
        let athlete = NSEntityDescription.insertNewObject(forEntityName: "Athlete", into: managedObjectContext) as! Athlete
        athlete.id = UUID()
        athlete.name = name
        athlete.team = team
        return athlete
    }
    
    /// Create a test skill with all required fields
    func createTestSkill(name: String = "Test Skill", routine: Routine, sectionOrder: Int16 = 1) -> Skill {
        let skill = NSEntityDescription.insertNewObject(forEntityName: "Skill", into: managedObjectContext) as! Skill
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
}
