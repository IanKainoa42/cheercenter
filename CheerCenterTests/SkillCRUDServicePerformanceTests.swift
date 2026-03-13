import XCTest
import CoreData
@testable import CheerCenter

final class SkillCRUDServicePerformanceTests: XCTestCase {
    var inMemoryContext: NSManagedObjectContext!
    var sut: SkillCRUDService!
    var routine: Routine!

    override func setUp() {
        super.setUp()
        inMemoryContext = PersistenceController(inMemory: trueinMemory: true).container.viewContext
        sut = SkillCRUDService(context: inMemoryContext)

        let team = Team(context: inMemoryContext)
        team.id = UUID()
        team.name = "Test Team"

        routine = Routine(context: inMemoryContext)
        routine.id = UUID()
        routine.name = "Test Routine"
        routine.team = team
    }

    override func tearDown() {
        sut = nil
        routine = nil
        inMemoryContext = nil
        super.tearDown()
    }

    func testUpdateSkillCategoryPerformance() {
        // Create 1000 skills to update
        var skills: [Skill] = []
        for i in 0..<1000 {
            if let skill = sut.addSkill(
                to: routine,
                name: "Skill \(i)",
                difficulty: "Level \(i % 6)",
                sectionName: "Stunts",
                sectionNumber: 1
            ) {
                skills.append(skill)
            }
        }

        // Ensure categories exist
        for categoryName in ["Tumbling", "Stunts", "Jumps", "Tosses", "Pyramid"] {
            let category = SkillCategory(context: inMemoryContext)
            category.id = UUID()
            category.name = categoryName
        }
        try? inMemoryContext.save()

        measure {
            for (index, skill) in skills.enumerated() {
                let categoryNames = ["Tumbling", "Stunts", "Jumps", "Tosses", "Pyramid"]
                let categoryName = categoryNames[index % categoryNames.count]

                sut.updateSkill(skill, categoryName: categoryName)
            }
        }
    }
}
