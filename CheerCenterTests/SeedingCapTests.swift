import CoreData
import XCTest

@testable import CheerCenter

@MainActor
final class SeedingCapTests: XCTestCase {
    var persistenceController: PersistenceController!
    var context: NSManagedObjectContext!
    var service: SeedingService!

    override func setUp() {
        super.setUp()
        persistenceController = PersistenceController(inMemory: true)
        context = persistenceController.container.viewContext
        service = SeedingService(context: context)
    }

    override func tearDown() {
        service = nil
        context = nil
        persistenceController = nil
        super.tearDown()
    }

    func testSeedingSkillCaps() async throws {
        // When
        let teamID = try await service.performSeeding()

        // Then
        let request: NSFetchRequest<Routine> = Routine.fetchRequest()
        request.predicate = NSPredicate(format: "team.id == %@", teamID as CVarArg)
        guard let routine = try context.fetch(request).first else {
            XCTFail("Routine should exist")
            return
        }

        let skillRequest: NSFetchRequest<Skill> = Skill.fetchRequest()
        skillRequest.predicate = NSPredicate(format: "routine == %@", routine)
        let skills = try context.fetch(skillRequest)

        // Count Running Tumbling Skills
        let runningTumblingSkills = skills.filter {
            $0.category?.name?.contains("Running Tumbling") == true
                || $0.sectionName == "Running Tumbling"
        }

        print("Seeded Running Tumbling Count: \(runningTumblingSkills.count)")

        // We expect exactly 5 based on the hard cap, OR slightly more if "Advanced" logic fills gaps, but definitely not 60.
        // The logic was: takeCount = 5.
        // Then it fills Elite (up to 5). Then Advanced (remainder). Then Pool (remainder).
        // It should differ slightly if the loop runs for multiple sub-categories, but "Running Tumbling" is usually one broad category mapping.

        XCTAssertLessThan(runningTumblingSkills.count, 15, "Should be well below 60")
        XCTAssertEqual(runningTumblingSkills.count, 5, "Should match the specific cap of 5")
    }
}
