import Combine
import CoreData
import Foundation
import SwiftUI

/// Service responsible for seeding fake data for testing purposes.
@MainActor
public final class SeedingService {
    private let context: NSManagedObjectContext
    private let coreDataService: BaseCoreDataService

    public init(context: NSManagedObjectContext) {
        self.context = context
        self.coreDataService = BaseCoreDataService(context: context)
    }

    /// Seeds a fake team with 20 athletes and a maxed-out routine.
    func seedFakeTeam() async throws {
        _ = try await performSeeding()
    }

    // Helper to fetch skills and then run the seeding
    func performSeeding() async throws -> UUID {
        // 5. Fetch Official Skills
        // Clear cache to ensure we get fresh data (especially if fallback logic changed)
        await OfficialSkillsData.shared.clearCache()

        // We need skills to seed the routine.
        // For now, we'll just get Level 6 skills as a default since we don't have a team level yet
        // In a real app, we'd use the team's actual level
        let level = 6
        let officialSkills = await OfficialSkillsData.shared.getSkillsForLevel(level)

        AppLogger.info(
            "Seeding: Fetched \(officialSkills.count) skills for level \(level)",
            category: .coreData)

        // DEBUG: Log categories found
        let categoriesFound = Set(officialSkills.map { $0.category })
        AppLogger.info(
            "Seeding: Categories found in raw data: \(categoriesFound)", category: .coreData)

        // DEBUG: Check for Standing Tumbling specifically
        let standingTumblingRaw = officialSkills.filter {
            $0.category.contains("Standing Tumbling")
        }
        AppLogger.info(
            "Seeding: Raw Standing Tumbling skills count: \(standingTumblingRaw.count)",
            category: .coreData)

        // Filter for high difficulty skills (Elite/Advanced)
        let highDifficultySkills = self.filterHighDifficultySkills(officialSkills)

        // Separate Stunt skills from others to apply specific logic
        let stuntSkills = highDifficultySkills.filter { $0.category.contains("Stunts") }
        let otherSkills = highDifficultySkills.filter { !$0.category.contains("Stunts") }

        var createdTeamID: UUID?

        do {
            try await coreDataService.performInBackgroundAndSave { backgroundContext in
                // 1. Create Team
                let team = Team(context: backgroundContext)
                team.id = UUID()
                team.name = "Seeded Team \(Date().formatted(date: .abbreviated, time: .shortened))"
                team.level = 6
                team.createdDate = Date()

                createdTeamID = team.id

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
                // 4. Create Sections
                let sectionNames = [
                    "Opening Stunt",
                    "Standing Tumbling",
                    "Running Tumbling",
                    "Jumps",
                    "Basket Tosses",
                    "Pyramid",
                ]

                var sectionCache: [String: Section] = [:]
                var sectionOrderCounter: Int16 = 0

                for sectionName in sectionNames {
                    let section = Section(context: backgroundContext)
                    section.id = UUID()
                    section.name = sectionName
                    section.order = sectionOrderCounter
                    section.routine = routine
                    sectionCache[sectionName] = section
                    sectionOrderCounter += 1
                }

                // 5. Assign Skills

                // Cache categories to avoid repeated fetches
                var categoryCache: [String: Category] = [:]

                // 5a. Assign Stunt Skills (Specific Logic: 4 skills, 3x4 groups, 1x5 groups)
                // We take up to 4 stunt skills
                let selectedStuntSkills = Array(stuntSkills.prefix(4))

                for (index, officialSkill) in selectedStuntSkills.enumerated() {
                    let skill = self.createSkill(
                        context: backgroundContext,
                        officialSkill: officialSkill,
                        routine: routine,
                        categoryCache: &categoryCache,
                        sectionCache: sectionCache
                    )

                    // Logic: 3 skills with 4 groups, 1 skill with 5 groups
                    // We'll make the 4th skill (index 3) have 5 groups, others 4.
                    let groupCount = (index == 3) ? 5 : 4
                    let groupsToAssign = Array(stuntGroups.prefix(groupCount))

                    for group in groupsToAssign {
                        skill.addToStuntGroups(group)
                    }
                    AppLogger.info(
                        "Seeding: Created Stunt skill '\(officialSkill.name)' with \(groupsToAssign.count) groups",
                        category: .coreData)
                }

                // 5b. Assign Toss Skills (Specific Logic: 1 skill with 3 groups)
                let tossSkills = highDifficultySkills.filter { $0.category.contains("Tosses") }
                if let tossSkill = tossSkills.first {
                    let skill = self.createSkill(
                        context: backgroundContext,
                        officialSkill: tossSkill,
                        routine: routine,
                        categoryCache: &categoryCache,
                        sectionCache: sectionCache
                    )

                    // Assign 3 groups
                    let groupsToAssign = Array(stuntGroups.prefix(3))
                    for group in groupsToAssign {
                        skill.addToStuntGroups(group)
                    }
                    AppLogger.info(
                        "Seeding: Created Toss skill '\(tossSkill.name)' with \(groupsToAssign.count) groups",
                        category: .coreData)
                }

                // 5c. Assign Other Skills (excluding Stunts and Tosses which are already handled)
                let remainingSkills = otherSkills.filter { !$0.category.contains("Tosses") }

                for officialSkill in remainingSkills {
                    // Determine participants based on category
                    let categoryName = officialSkill.category
                    let isStuntLike =
                        categoryName.contains("Stunts") || categoryName.contains("Pyramid")
                        || categoryName.contains("Tosses")

                    let isJump = officialSkill.name.localizedCaseInsensitiveContains("Jump")
                    let isStandingTumbling = categoryName.contains("Standing Tumbling") && !isJump

                    if isStuntLike {
                        // Create ONE skill entity for the stunt
                        let skill = self.createSkill(
                            context: backgroundContext,
                            officialSkill: officialSkill,
                            routine: routine,
                            categoryCache: &categoryCache,
                            sectionCache: sectionCache
                        )
                        // Assign ALL stunt groups to this single skill
                        for group in stuntGroups {
                            skill.addToStuntGroups(group)
                        }
                        AppLogger.info(
                            "Seeding: Created 1 skill instance for '\(officialSkill.name)' with \(stuntGroups.count) groups",
                            category: .coreData)
                    } else if isStandingTumbling {
                        // Create ONE skill entity for the standing tumbling skill
                        let skill = self.createSkill(
                            context: backgroundContext,
                            officialSkill: officialSkill,
                            routine: routine,
                            categoryCache: &categoryCache,
                            sectionCache: sectionCache
                        )

                        // Determine count based on difficulty
                        let count: Int
                        if officialSkill.difficulty.localizedCaseInsensitiveContains("Elite") {
                            count = 10  // Most (for 20 athletes)
                        } else if officialSkill.difficulty.localizedCaseInsensitiveContains(
                            "Advanced")
                        {
                            count = 9  // Majority (for 20 athletes)
                        } else {
                            count = athletes.count  // Default fallback
                        }

                        // Assign athletes
                        let athletesToAssign = Array(athletes.prefix(count))
                        for athlete in athletesToAssign {
                            skill.addToAthletes(athlete)
                        }
                        AppLogger.info(
                            "Seeding: Created Standing Tumbling skill '\(officialSkill.name)' (\(officialSkill.difficulty)) with \(athletesToAssign.count) athletes",
                            category: .coreData)
                    } else {
                        // Create ONE skill entity for the individual skill (Running Tumbling, Jumps)
                        let skill = self.createSkill(
                            context: backgroundContext,
                            officialSkill: officialSkill,
                            routine: routine,
                            categoryCache: &categoryCache,
                            sectionCache: sectionCache
                        )
                        // Assign ALL athletes to this single skill
                        for athlete in athletes {
                            skill.addToAthletes(athlete)
                        }
                        AppLogger.info(
                            "Seeding: Created 1 skill instance for '\(officialSkill.name)' with \(athletes.count) athletes",
                            category: .coreData)
                    }
                }
            }
        } catch {
            // ... (error handling remains same)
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

        guard let id = createdTeamID else {
            throw NSError(
                domain: "SeedingService", code: -1,
                userInfo: [NSLocalizedDescriptionKey: "Failed to create team ID"])
        }
        return id
    }

    private func createSkill(
        context: NSManagedObjectContext,
        officialSkill: OfficialSkill,
        routine: Routine,
        categoryCache: inout [String: Category],
        sectionCache: [String: Section]
    ) -> Skill {
        let skill = Skill(context: context)
        skill.id = UUID()
        skill.name = officialSkill.name
        skill.difficulty = officialSkill.difficulty

        // Set required scalar properties
        skill.isSequence = false
        skill.isSpecialized = false
        skill.sectionOrder = 0

        // Handle Category Relationship
        let categoryName = officialSkill.category
        let category: Category

        if let cached = categoryCache[categoryName] {
            category = cached
        } else {
            // Try to fetch existing category
            let request: NSFetchRequest<Category> = Category.fetchRequest()
            request.predicate = NSPredicate(format: "name == %@", categoryName)

            if let existing = (try? context.fetch(request))?.first {
                category = existing
            } else {
                // Create new category if not found
                let newCategory = Category(context: context)
                newCategory.id = UUID()
                newCategory.name = categoryName
                newCategory.displayOrder = 0
                newCategory.isMainCategory = true
                category = newCategory
            }
            categoryCache[categoryName] = category
        }

        skill.category = category
        skill.routine = routine

        // Handle Section Relationship
        let targetSectionName = self.sectionName(for: categoryName)

        if let section = sectionCache[targetSectionName] {
            skill.section = section
            skill.sectionName = targetSectionName

            // Update section order for skill
            let currentCount = section.skills?.count ?? 0
            skill.sectionOrder = Int16(currentCount)
        } else {
            // Fallback if no specific section map
            skill.sectionName = targetSectionName
        }

        return skill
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
            "Standing Tumbling": ["Standing Tumbling"],
            "Running Tumbling": ["Running Tumbling"],
            "Jumps": ["Standing Tumbling"],  // Jumps are often listed under Standing Tumbling
            "Tosses": ["Tosses"],
            "Pyramids": ["Pyramid"],
        ]

        // Group skills by their actual category
        let skillsByCategory = Dictionary(grouping: skills, by: { $0.category })

        for (broadCategory, specificCategories) in categoryMapping {
            var pool: [OfficialSkill] = []

            // Collect all skills for this broad category
            // Collect all skills for this broad category
            for specificCategory in specificCategories {
                // Robust matching: Check for exact match, then try case-insensitive/trimmed match
                if let categorySkills = skillsByCategory[specificCategory] {
                    pool.append(contentsOf: categorySkills)
                } else {
                    // Fallback: search for keys that match when normalized
                    let normalizedTarget = specificCategory.trimmingCharacters(
                        in: .whitespacesAndNewlines
                    ).lowercased()
                    for (key, val) in skillsByCategory {
                        let normalizedKey = key.trimmingCharacters(in: .whitespacesAndNewlines)
                            .lowercased()
                        if normalizedKey == normalizedTarget {
                            pool.append(contentsOf: val)
                        }
                    }
                }
            }

            // Special filtering for Jumps
            if broadCategory == "Jumps" {
                pool = pool.filter { $0.name.localizedCaseInsensitiveContains("Jump") }
            } else if broadCategory == "Standing Tumbling" {
                let initialCount = pool.count
                // Exclude jumps from Standing Tumbling pool
                pool = pool.filter { !$0.name.localizedCaseInsensitiveContains("Jump") }
                AppLogger.info(
                    "Seeding: Standing Tumbling pool. Initial: \(initialCount), After Jump Filter: \(pool.count)",
                    category: .coreData)

                // Log the difficulties found in the pool
                let difficulties = pool.map { $0.difficulty }
                AppLogger.info(
                    "Seeding: Standing Tumbling Difficulties: \(difficulties)", category: .coreData)
            }

            // Filter for Elite and Advanced separately
            let eliteSkills = pool.filter {
                $0.difficulty.localizedCaseInsensitiveContains("Elite")
            }
            let advancedSkills = pool.filter {
                $0.difficulty.localizedCaseInsensitiveContains("Advanced")
            }

            if broadCategory == "Standing Tumbling" {
                AppLogger.info(
                    "Seeding: Standing Tumbling - Elite: \(eliteSkills.count), Advanced: \(advancedSkills.count)",
                    category: .coreData)
            }

            var categorySelected: [OfficialSkill] = []

            if broadCategory == "Standing Tumbling" {
                // Specific logic for Standing Tumbling: 1 Advanced, 1 Elite
                if let elite = eliteSkills.randomElement() {
                    categorySelected.append(elite)
                } else {
                    // Fallback if no Elite found
                    AppLogger.error(
                        "Seeding: No Elite Standing Tumbling found!", category: .coreData)
                }

                if let advanced = advancedSkills.randomElement() {
                    categorySelected.append(advanced)
                } else {
                    // Fallback if no Advanced found
                    AppLogger.error(
                        "Seeding: No Advanced Standing Tumbling found!", category: .coreData)
                }

                // DEBUG FALLBACK: If still empty, force add a skill
                if categorySelected.isEmpty {
                    let debugSkill = OfficialSkill(
                        name: "DEBUG STANDING TUCK",
                        difficulty: "Level Appropriate",
                        isSequence: false,
                        sequenceSkills: nil as String?,
                        category: "Standing Tumbling",
                        level: 6
                    )
                    categorySelected.append(debugSkill)
                }
            } else {
                // Standard logic for other categories

                // Determine how many skills to take
                // Stunts need at least 4 unique Elite skills for max DoD. We take 8 to be safe.
                // Running Tumbling needs variety.
                let takeCount =
                    (broadCategory == "Stunts" || broadCategory == "Running Tumbling") ? 8 : 4

                // 1. Fill with Elite skills first
                let shuffledElite = eliteSkills.shuffled()
                categorySelected.append(contentsOf: shuffledElite.prefix(takeCount))

                // 2. If we need more, fill with Advanced skills
                if categorySelected.count < takeCount {
                    let remainingNeeded = takeCount - categorySelected.count
                    let shuffledAdvanced = advancedSkills.shuffled()
                    categorySelected.append(contentsOf: shuffledAdvanced.prefix(remainingNeeded))
                }

                // 3. If still need more (e.g. Tosses might only have Level Appropriate), fill with whatever is left
                if categorySelected.count < takeCount {
                    let remainingNeeded = takeCount - categorySelected.count
                    let remainingPool = pool.filter { skill in
                        !categorySelected.contains(where: { $0.id == skill.id })
                    }
                    let shuffledRemaining = remainingPool.shuffled()
                    categorySelected.append(contentsOf: shuffledRemaining.prefix(remainingNeeded))
                }
            }

            selectedSkills.append(contentsOf: categorySelected)

            AppLogger.info(
                "Selected \(categorySelected.count) skills for \(broadCategory) (Elite: \(eliteSkills.count), Advanced: \(advancedSkills.count))",
                category: .coreData)
        }

        return selectedSkills
    }

    private func sectionName(for category: String) -> String {
        if category.contains("Standing Tumbling") { return "Standing Tumbling" }
        if category.contains("Running Tumbling") { return "Running Tumbling" }
        if category.contains("Tumbling") { return "Running Tumbling" }  // Fallback

        if category.contains("Stunts") { return "Opening Stunt" }
        if category.contains("Jumps") { return "Jumps" }
        if category.contains("Tosses") { return "Basket Tosses" }
        if category.contains("Pyramid") { return "Pyramid" }

        return "Section 1"
    }
}
