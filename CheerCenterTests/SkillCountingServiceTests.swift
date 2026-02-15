import CoreData
import XCTest

@testable import CheerCenter

class SkillCountingServiceTests: XCTestCase {
    var context: NSManagedObjectContext!
    var service: SkillCountingService!
    var routine: Routine!

    override func setUp() {
        super.setUp()
        // Setup in-memory Core Data
        let container = NSPersistentContainer(name: "CheerCenter")
        let description = NSPersistentStoreDescription()
        description.type = NSInMemoryStoreType
        container.persistentStoreDescriptions = [description]
        container.loadPersistentStores { _, error in
            if let error = error {
                fatalError("Failed to load store: \(error)")
            }
        }
        context = container.viewContext
        service = SkillCountingService.shared

        // Setup base routine
        routine = Routine(context: context)
        routine.id = UUID()
    }

    override func tearDown() {
        routine = nil
        service = nil
        context = nil
        super.tearDown()
    }

    func testStuntGroupCounting() {
        // Arrange
        let stuntSkill = Skill(context: context)
        stuntSkill.id = UUID()
        stuntSkill.name = "Switch Up"
        stuntSkill.sectionName = "Stunts"
        // derivedCategoryType should detect Stunts
        let category = SkillCategory(context: context)
        category.name = "Stunts"
        stuntSkill.category = category

        stuntSkill.difficulty = "Elite Level Appropriate"

        // Add 3 stunt groups
        let g1 = StuntGroup(context: context)
        g1.id = UUID()
        g1.createdDate = Date()
        let g2 = StuntGroup(context: context)
        g2.id = UUID()
        g2.createdDate = Date()
        let g3 = StuntGroup(context: context)
        g3.id = UUID()
        g3.createdDate = Date()
        stuntSkill.addToStuntGroups(NSSet(array: [g1, g2, g3]))

        routine.addToSkills(stuntSkill)

        // Act
        let counts = service.countSkills(for: routine)

        // Assert
        let stunts = counts.first { $0.categoryName == "Stunts" }
        XCTAssertNotNil(stunts, "Should have Stunts category")
        XCTAssertEqual(stunts?.elite, 3, "Should count 3 groups for elite skill")
        XCTAssertEqual(stunts?.total, 3)
    }

    func testAthleteCounting() {
        // Arrange
        let tumbleSkill = Skill(context: context)
        tumbleSkill.id = UUID()
        tumbleSkill.name = "Back Handspring"
        tumbleSkill.sectionName = "Standing Tumbling"
        let category = SkillCategory(context: context)
        category.name = "Standing Tumbling"
        tumbleSkill.category = category

        tumbleSkill.difficulty = "Level Appropriate"

        // Add 5 athletes
        for _ in 0..<5 {
            let a = Athlete(context: context)
            a.id = UUID()
            tumbleSkill.addToAthletes(a)
        }

        routine.addToSkills(tumbleSkill)

        // Act
        let counts = service.countSkills(for: routine)

        // Assert
        let tumbling = counts.first { $0.categoryName == "Standing Tumbling" }
        XCTAssertNotNil(tumbling, "Should have Standing Tumbling category")
        XCTAssertEqual(tumbling?.levelAppropriate, 5, "Should count 5 athletes")
        XCTAssertEqual(tumbling?.total, 5)
    }

    func testAdvancedDifficultyCounting() {
        // Arrange
        let jumpSkill = Skill(context: context)
        jumpSkill.id = UUID()
        jumpSkill.name = "Toe Touch"
        jumpSkill.sectionName = "Jumps"
        // Ensure "Jump" keyword triggers categorization if category nil, or set category
        let category = SkillCategory(context: context)
        category.name = "Jumps"
        jumpSkill.category = category

        jumpSkill.difficulty = "Advanced Level Appropriate"

        for _ in 0..<10 {
            let a = Athlete(context: context)
            a.id = UUID()
            jumpSkill.addToAthletes(a)
        }

        routine.addToSkills(jumpSkill)

        // Act
        let counts = service.countSkills(for: routine)

        // Assert
        let jumps = counts.first { $0.categoryName == "Jumps" }
        XCTAssertEqual(jumps?.advanced, 10)
    }

    func testMultipleSkillsSameCategory() {
        // Arrange: 2 Stunt skills in same category
        // Skill 1: 2 groups, Level Approprite
        let s1 = Skill(context: context)
        s1.id = UUID()
        s1.sectionName = "Stunts"
        s1.difficulty = "Level Appropriate"
        let c1 = SkillCategory(context: context)
        c1.name = "Stunts"
        s1.category = c1
        let g1 = StuntGroup(context: context)
        g1.id = UUID()
        g1.createdDate = Date()
        let g2 = StuntGroup(context: context)
        g2.id = UUID()
        g2.createdDate = Date()
        s1.addToStuntGroups(NSSet(array: [g1, g2]))

        // Skill 2: 2 groups, Elite
        let s2 = Skill(context: context)
        s2.id = UUID()
        s2.sectionName = "Stunts"
        s2.difficulty = "Elite Level Appropriate"
        s2.category = c1
        let g3 = StuntGroup(context: context)
        g3.id = UUID()
        g3.createdDate = Date()
        let g4 = StuntGroup(context: context)
        g4.id = UUID()
        g4.createdDate = Date()
        s2.addToStuntGroups(NSSet(array: [g3, g4]))

        routine.addToSkills(s1)
        routine.addToSkills(s2)

        // Act
        let counts = service.countSkills(for: routine)

        // Assert
        let stunts = counts.first { $0.categoryName == "Stunts" }
        XCTAssertEqual(stunts?.levelAppropriate, 2)
        XCTAssertEqual(stunts?.elite, 2)
        XCTAssertEqual(stunts?.total, 4)
    }
}
