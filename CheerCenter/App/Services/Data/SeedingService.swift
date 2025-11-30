import CoreData
import Foundation
import SwiftUI

/// Service responsible for seeding fake data for testing purposes.
@MainActor
public class SeedingService {
    private let context: NSManagedObjectContext
    private let coreDataService: BaseCoreDataService

    init(context: NSManagedObjectContext) {
        self.context = context
        self.coreDataService = BaseCoreDataService(context: context)
    }

    /// Seeds a fake team with 20 athletes and a maxed-out routine.
    func seedFakeTeam() async throws {
        try await performSeeding()
    }

    // Helper to fetch skills and then run the seeding
    func performSeeding() async throws {
        // Fetch Level 6 skills first
        let allSkills = await OfficialSkillsData.shared.getSkillsForLevel(6)

        // Filter for high difficulty skills
        let highDifficultySkills = filterHighDifficultySkills(allSkills)

        do {
            try await coreDataService.performInBackgroundAndSave { backgroundContext in
                // 1. Create Team
                let team = Team(context: backgroundContext)
                team.id = UUID()
                team.name = "Seeded Team \(Date().formatted(date: .abbreviated, time: .shortened))"
                team.level = 6
                team.createdDate = Date()

                // 2. Create 20 Athletes
                var athletes: [Athlete] = []
                let athleteNames = (0..<20).map { index -> String in
                    let letter = String(UnicodeScalar(UInt8(65 + index)))  // A, B, C...
                    return "Athlete \(letter)"
                }

                for name in athleteNames {
                    let athlete = Athlete(context: backgroundContext)
                    athlete.id = UUID()
                    athlete.name = name
                    athlete.team = team
                    athletes.append(athlete)
                }

                // 2b. Create Stunt Groups (5 groups of 4)
                var stuntGroups: [StuntGroup] = []
                for i in 0..<5 {
                    let group = StuntGroup(context: backgroundContext)
                    group.id = UUID()
                    group.name = "Group \(i + 1)"
                    group.createdDate = Date()
                    group.team = team

                    // Assign positions (4 athletes per group)
                    let startIndex = i * 4
                    if startIndex + 3 < athletes.count {
                        group.flyer = athletes[startIndex]
                        group.mainBase = athletes[startIndex + 1]
                        group.sideBase = athletes[startIndex + 2]
                        group.spotter = athletes[startIndex + 3]
                    }
                    stuntGroups.append(group)
                }

                // 3. Create Routine
                let routine = Routine(context: backgroundContext)
                routine.id = UUID()
                routine.createdDate = Date()
                routine.team = team

                // 4. Create Sections
                // Map category names to section names
                let categoryToSectionName: [String: String] = [
                    "Stunts": "Opening Stunt",
                    "Tumbling": "Running Tumbling",
                    "Jumps": "Jumps",
                    "Tosses": "Basket Tosses",
                    "Pyramids": "Pyramid",
                ]

                var sectionCache: [String: Section] = [:]
                var sectionOrderCounter: Int16 = 0

                for (_, sectionName) in categoryToSectionName {
                    let section = Section(context: backgroundContext)
                    section.id = UUID()
                    section.name = sectionName
                    section.order = sectionOrderCounter
                    section.routine = routine
                    sectionCache[sectionName] = section
                    sectionOrderCounter += 1
                }

                // 5. Assign Skills
                // We'll add a few skills per category to make it "maxed out"

                // Cache categories to avoid repeated fetches
                var categoryCache: [String: Category] = [:]

                for officialSkill in highDifficultySkills {
                    let skill = Skill(context: backgroundContext)
                    skill.id = UUID()
                    skill.name = officialSkill.name
                    skill.difficulty = officialSkill.difficulty

                    // Set required scalar properties
                    skill.isSequence = false
                    skill.isSpecialized = false
                    skill.sectionOrder = 0  // Default, will update if we track order within section

                    // Handle Category Relationship
                    let categoryName = officialSkill.category
                    let category: Category

                    if let cached = categoryCache[categoryName] {
                        category = cached
                    } else {
                        // Try to fetch existing category
                        let request: NSFetchRequest<Category> = Category.fetchRequest()
                        request.predicate = NSPredicate(format: "name == %@", categoryName)

                        if let existing = (try? backgroundContext.fetch(request))?.first {
                            category = existing
                        } else {
                            // Create new category if not found
                            let newCategory = Category(context: backgroundContext)
                            newCategory.id = UUID()
                            newCategory.name = categoryName
                            newCategory.displayOrder = 0
                            newCategory.isMainCategory = true  // Set required property
                            category = newCategory
                        }
                        categoryCache[categoryName] = category
                    }

                    skill.category = category
                    skill.routine = routine

                    // Handle Section Relationship
                    if let sectionName = categoryToSectionName[categoryName],
                        let section = sectionCache[sectionName]
                    {
                        skill.section = section
                        skill.sectionName = sectionName

                        // Update section order for skill
                        let currentCount = section.skills?.count ?? 0
                        skill.sectionOrder = Int16(currentCount)
                    } else {
                        // Fallback if no specific section map
                        skill.sectionName = "General"
                    }

                    // 6. Assign Participation
                    // Stunts, Pyramids, Tosses -> Assign ALL Stunt Groups to create max participation
                    // (Multiple groups can perform the same skill - e.g., 5 groups all doing "Double Up")
                    // Tumbling, Jumps -> Assign All Athletes

                    let isStuntLike =
                        categoryName.contains("Stunts") || categoryName.contains("Pyramid")
                        || categoryName.contains("Tosses")

                    if isStuntLike {
                        // Assign all stunt groups to this skill for maximum participation
                        // For team of 20: 5 groups = max participation, 4 groups = most participation
                        for group in stuntGroups {
                            skill.addToStuntGroups(group)
                        }
                        AppLogger.info(
                            "Seeding: Assigned \(stuntGroups.count) stunt groups to '\(skill.name ?? "unknown")'",
                            category: .coreData)
                    } else {
                        for athlete in athletes {
                            skill.addToAthletes(athlete)
                        }
                    }
                }
            }
        } catch {
            // Log detailed validation errors
            let nsError = error as NSError
            if let detailedErrors = nsError.userInfo[NSDetailedErrorsKey] as? [NSError] {
                for detailedError in detailedErrors {
                    AppLogger.error(
                        "Validation Error: \(detailedError.localizedDescription)",
                        category: .coreData)
                    if let keys = detailedError.userInfo[NSValidationKeyErrorKey] {
                        AppLogger.error("Invalid Key: \(keys)", category: .coreData)
                    }
                }
            } else {
                AppLogger.error(
                    "Seeding Error: \(nsError.localizedDescription)", category: .coreData)
                if let validationError = nsError.userInfo[NSLocalizedDescriptionKey] {
                    AppLogger.error("Failure Reason: \(validationError)", category: .coreData)
                }
            }
            throw error
        }
    }

    private func filterHighDifficultySkills(_ skills: [OfficialSkill]) -> [OfficialSkill] {
        var selectedSkills: [OfficialSkill] = []

        // Define mapping from broad category to specific OfficialSkill categories
        let categoryMapping: [String: [String]] = [
            "Stunts": [
                "Stunts - Inversion Style",
                "Stunts - Release Style",
                "Stunts - Twisting",
                "Stunts - Combination/Other",
                "Stunts - Dismount",
            ],
            "Tumbling": ["Standing Tumbling", "Running Tumbling"],
            "Jumps": ["Standing Tumbling"],  // Jumps are often listed under Standing Tumbling
            "Tosses": ["Tosses"],
            "Pyramids": ["Pyramid"],
        ]

        // Group skills by their actual category
        let skillsByCategory = Dictionary(grouping: skills, by: { $0.category })

        for (broadCategory, specificCategories) in categoryMapping {
            var pool: [OfficialSkill] = []

            // Collect all skills for this broad category
            for specificCategory in specificCategories {
                if let categorySkills = skillsByCategory[specificCategory] {
                    pool.append(contentsOf: categorySkills)
                }
            }

            // Special filtering for Jumps
            if broadCategory == "Jumps" {
                pool = pool.filter { $0.name.localizedCaseInsensitiveContains("Jump") }
            }

            // Filter for Elite/Advanced
            let eliteSkills = pool.filter {
                $0.difficulty.localizedCaseInsensitiveContains("Elite")
                    || $0.difficulty.localizedCaseInsensitiveContains("Advanced")  // Fallback to Advanced if Elite is scarce
            }

            // Prefer Elite, but take Advanced if needed to fill the count
            let sourceSkills = eliteSkills.isEmpty ? pool : eliteSkills

            // Select skills
            let count = sourceSkills.count
            if count > 0 {
                // Take more skills for Stunts/Tumbling to ensure coverage
                let takeCount = (broadCategory == "Stunts" || broadCategory == "Tumbling") ? 8 : 4
                let take = min(takeCount, count)
                let shuffled = sourceSkills.shuffled()
                selectedSkills.append(contentsOf: shuffled.prefix(take))

                AppLogger.info(
                    "Selected \(take) skills for \(broadCategory) from pool of \(count)",
                    category: .coreData)
            } else {
                AppLogger.warning(
                    "No skills found for category: \(broadCategory)", category: .coreData)
            }
        }

        return selectedSkills
    }

    private func sectionName(for category: String) -> String {
        if category.contains("Stunts") { return "Opening Stunt" }
        if category.contains("Tumbling") { return "Running Tumbling" }
        if category.contains("Jumps") { return "Jumps" }
        if category.contains("Tosses") { return "Basket Tosses" }
        if category.contains("Pyramid") { return "Pyramid" }
        return "General"
    }
}
