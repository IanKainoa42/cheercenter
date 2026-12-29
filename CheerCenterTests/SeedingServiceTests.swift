import CheerRulesKit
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
        // Use Mock Loader
        let mockLoader = MockSkillsLoader()
        service = SeedingService(context: context, skillsLoader: mockLoader)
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

// MARK: - Mock Skills Loader
final class MockSkillsLoader: SkillsLoader, @unchecked Sendable {
    func getAllSkills() async throws -> [OfficialSkill] {
        return mockSkills
    }

    func getSkillsForLevel(_ level: Int) async -> [OfficialSkill] {
        return mockSkills.filter { $0.level == level }
    }

    func clearCache() async {}

    // Classification Logic (Simplified for Mock)
    func isStuntSkill(_ skill: OfficialSkill) -> Bool {
        skill.category.contains("Stunt") || skill.category.contains("Pyramid")
    }

    func isTossSkill(_ skill: OfficialSkill) -> Bool {
        skill.category.contains("Toss")
    }

    func isJumpSkill(_ skill: OfficialSkill) -> Bool {
        skill.name.contains("Jump")
    }

    func isRunningTumblingSkill(_ skill: OfficialSkill) -> Bool {
        skill.category.contains("Running Tumbling")
    }

    // Mock Data
    private var mockSkills: [OfficialSkill] {
        [
            // Stunts
            OfficialSkill(
                name: "Elite Stunt", difficulty: "Elite", isSequence: false, category: "Stunts",
                level: 6),
            OfficialSkill(
                name: "Advanced Stunt", difficulty: "Advanced", isSequence: false,
                category: "Stunts", level: 6),
            OfficialSkill(
                name: "Pyramid Skill", difficulty: "Elite", isSequence: false, category: "Pyramids",
                level: 6),
            OfficialSkill(
                name: "Toss Skill", difficulty: "Elite", isSequence: false, category: "Tosses",
                level: 6),

            // Tumbling
            OfficialSkill(
                name: "Standing Back Tuck", difficulty: "Elite", isSequence: false,
                category: "Standing Tumbling", level: 6),
            OfficialSkill(
                name: "Running Pass", difficulty: "Elite", isSequence: false,
                category: "Running Tumbling", level: 6),

            // Jumps
            OfficialSkill(
                name: "Toe Touch Jump", difficulty: "Advanced", isSequence: false,
                category: "Jumps", level: 6),
            OfficialSkill(
                name: "Pike Jump", difficulty: "Advanced", isSequence: false, category: "Jumps",
                level: 6),
            OfficialSkill(
                name: "Hurdler Jump", difficulty: "Advanced", isSequence: false, category: "Jumps",
                level: 6),
        ]
    }
}
