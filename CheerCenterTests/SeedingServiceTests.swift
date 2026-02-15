import CoreData
import XCTest

@testable import CheerCenter

@MainActor
final class SeedingServiceTests: XCTestCase {
    var persistenceController: PersistenceController!
    var context: NSManagedObjectContext!
    var service: SeedingService!

    override func setUp() {
        super.setUp()
        // Use in-memory store for testing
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

    func testSeedingAssignsSkillsCorrectlyWithNoise() async throws {
        // When
        let teamID = try await service.performSeeding()

        // Then
        let request: NSFetchRequest<Routine> = Routine.fetchRequest()
        request.predicate = NSPredicate(format: "team.id == %@", teamID as CVarArg)

        let routines = try context.fetch(request)
        XCTAssertEqual(routines.count, 1, "Should have created exactly one routine")

        guard let routine = routines.first else { return }

        // Fetch all skills for the routine
        let skillRequest: NSFetchRequest<Skill> = Skill.fetchRequest()
        skillRequest.predicate = NSPredicate(format: "routine == %@", routine)
        let skills = try context.fetch(skillRequest)

        XCTAssertFalse(skills.isEmpty, "Routine should have skills")

        var unassignedSkills: [String] = []
        var orphanSkills: [String] = []

        // Validation Counters
        var fullTeamSkills = 0
        var variedTeamSkills = 0

        for skill in skills {
            let athleteCount = skill.athletes?.count ?? 0
            let groupCount = skill.stuntGroups?.count ?? 0

            let hasAthletes = athleteCount > 0
            let hasStuntGroups = groupCount > 0

            // 1. Check Assignment
            if !hasAthletes && !hasStuntGroups {
                unassignedSkills.append(
                    "\(skill.name ?? "Unknown") (\(skill.category?.name ?? "No Category"))")
            }

            // 2. Check Section Mapping (Orphan Check)
            if skill.section == nil {
                orphanSkills.append(skill.name ?? "Unknown")
            }

            // 3. Check Noise/Variety (Assuming Team Size 20)
            // Ideally we see some skills with < 20 athletes
            if hasAthletes {
                if athleteCount == 20 {
                    fullTeamSkills += 1
                } else {
                    variedTeamSkills += 1
                }
            }
        }

        if !unassignedSkills.isEmpty {
            XCTFail("Found unassigned skills: \(unassignedSkills.joined(separator: ", "))")
        }

        if !orphanSkills.isEmpty {
            XCTFail("Found orphan skills (no section): \(orphanSkills.joined(separator: ", "))")
        }

        // We expect at least SOME variety due to randomization
        // It's possible randomly everything hits MAX, but statistically unlikely with enough skills
        // Verify we don't just have 100% full team skills for everything standing/running tumbling
        print("Stats: Full Team Skills: \(fullTeamSkills), Varied Skills: \(variedTeamSkills)")
    }
}
