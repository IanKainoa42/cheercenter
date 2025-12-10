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

        // Filter for high difficulty skills (Elite/Advanced)
        let highDifficultySkills = self.filterHighDifficultySkills(officialSkills)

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
                var categoryCache: [String: Category] = [:]

                for officialSkill in highDifficultySkills {
                    // Create the skill
                    let skill = self.createSkill(
                        context: backgroundContext,
                        officialSkill: officialSkill,
                        routine: routine,
                        categoryCache: &categoryCache,
                        sectionCache: sectionCache
                    )

                    // Assign Participants with Jitter/Noise + Safety Checks
                    self.assignRandomizedParticipants(
                        skill: skill,
                        officialSkill: officialSkill,
                        availableAthletes: athletes,
                        availableGroups: stuntGroups
                    )
                }
            }
        } catch {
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

            // Auto-increment order
            let currentCount = section.skills?.count ?? 0
            skill.sectionOrder = Int16(currentCount)
        } else {
            // CRITICAL SCRIPT FIX:
            // If the section name mapping fails, default to "Section 1" (Opening Stunt here)
            // This prevents orphan skills that don't appear in the UI.
            AppLogger.error(
                "Seeding: Invalid section map '\(targetSectionName)' for category '\(categoryName)'. Defaulting to Section 1.",
                category: .coreData)

            if let fallbackSection = sectionCache["Opening Stunt"] {
                skill.section = fallbackSection
                skill.sectionName = "Opening Stunt"
            }
        }

        return skill
    }

    /// Assigns athletes or stunt groups with randomized quantities ("noise")
    /// while strictly adhering to score sheet requirements (Majority vs Most vs Full Team).
    private func assignRandomizedParticipants(
        skill: Skill,
        officialSkill: OfficialSkill,
        availableAthletes: [Athlete],
        availableGroups: [StuntGroup]
    ) {
        let categoryName = officialSkill.category
        let difficulty = officialSkill.difficulty
        let TotalAthletes = availableAthletes.count
        let TotalGroups = availableGroups.count

        // 1. Identify Skill Type
        let isStuntLike =
            categoryName.contains("Stunts") || categoryName.contains("Pyramid")
            || categoryName.contains("Tosses")
        let isJump = officialSkill.name.localizedCaseInsensitiveContains("Jump")
        let isStandingTumbling = categoryName.contains("Standing Tumbling") && !isJump
        let isRunningTumbling =
            categoryName.contains("Running Tumbling")
            || categoryName.contains("Tumbling") && !isStandingTumbling && !isJump

        // 2. Determine Target Count (Min Threshold) to hit Score Requirements
        // Reference: Varsity Scoring Rubric
        // Elite Skills: "Most" (75% of team)
        // Advanced Skills: "Majority" (50% + 1)

        if isStuntLike {
            // Stunt Logic
            // Majority of Groups = 3 (for 5 groups)
            // Most/Full = 4 or 5

            var targetCount = 0

            if difficulty.localizedCaseInsensitiveContains("Elite") {
                // Elite Stunts need acceptable range: 4 or 5 groups
                // Add noise: 70% chance of max (5), 30% chance of 4
                targetCount = (Double.random(in: 0...1) < 0.7) ? TotalGroups : (TotalGroups - 1)
            } else {
                // Advanced/Level Appropriate
                // Range: 3 to 5 groups
                targetCount = Int.random(in: 3...TotalGroups)
            }

            // Ensure bounds
            targetCount = max(1, min(targetCount, TotalGroups))

            let selectedGroups = Array(availableGroups.shuffled().prefix(targetCount))
            for group in selectedGroups {
                skill.addToStuntGroups(group)
            }

            AppLogger.info(
                "Seeding: Assigned \(targetCount) groups to '\(skill.name ?? "")' (Stunt-like)",
                category: .coreData)

        } else if isStandingTumbling || isRunningTumbling || isJump {
            // Individual Skill Logic
            // Majority (50%+1) = 11 (for 20)
            // Most (75%) = 15 (for 20)
            // Full = 20

            var minCount = 11  // Default Majority
            let maxCount = TotalAthletes

            if difficulty.localizedCaseInsensitiveContains("Elite") {
                // Elite Tumbling needs "Most" (75%)
                minCount = Int(ceil(Double(TotalAthletes) * 0.75))
            } else {
                // Advanced needs "Majority" (50% + 1)
                minCount = Int(ceil(Double(TotalAthletes) * 0.5)) + 1
            }

            // Apply Noise: Randomize between valid min and max
            let targetCount = Int.random(in: minCount...maxCount)

            let selectedAthletes = Array(availableAthletes.shuffled().prefix(targetCount))
            for athlete in selectedAthletes {
                skill.addToAthletes(athlete)
            }

            AppLogger.info(
                "Seeding: Assigned \(targetCount) athletes to '\(skill.name ?? "")' (Individual)",
                category: .coreData)
        } else {
            // Fallback for unknown types (e.g. catch-alls): Assign Full Team
            for athlete in availableAthletes {
                skill.addToAthletes(athlete)
            }
            AppLogger.warning(
                "Seeding: Fallback assignment used for '\(skill.name ?? "")'", category: .coreData)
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
                // Exclude jumps from Standing Tumbling pool
                pool = pool.filter { !$0.name.localizedCaseInsensitiveContains("Jump") }
            }

            // Filter for Elite and Advanced separately
            let eliteSkills = pool.filter {
                $0.difficulty.localizedCaseInsensitiveContains("Elite")
            }
            let advancedSkills = pool.filter {
                $0.difficulty.localizedCaseInsensitiveContains("Advanced")
            }

            var categorySelected: [OfficialSkill] = []

            if broadCategory == "Standing Tumbling" {
                // Specific logic for Standing Tumbling: 1 Advanced, 1 Elite
                if let elite = eliteSkills.randomElement() {
                    categorySelected.append(elite)
                }
                if let advanced = advancedSkills.randomElement() {
                    categorySelected.append(advanced)
                }
                // DEBUG FALLBACK: If still empty, force add a skill
                if categorySelected.isEmpty {
                    if let anySkill = pool.randomElement() {
                        categorySelected.append(anySkill)
                    }
                }
            } else {
                // Standard logic for other categories

                // Determine how many skills to take
                // Stunts need at least 4 unique Elite skills for max DoD. We take 8 to be safe and varied
                // Running Tumbling can be excessive if we take too many, so we cap it lower.
                let takeCount: Int
                if broadCategory == "Stunts" {
                    takeCount = 8
                } else if broadCategory == "Running Tumbling" {
                    takeCount = 5
                } else {
                    takeCount = 4
                }

                // 1. Fill with Elite skills first
                let shuffledElite = eliteSkills.shuffled()
                categorySelected.append(contentsOf: shuffledElite.prefix(takeCount))

                // 2. If we need more, fill with Advanced skills
                if categorySelected.count < takeCount {
                    let remainingNeeded = takeCount - categorySelected.count
                    let shuffledAdvanced = advancedSkills.shuffled()
                    categorySelected.append(contentsOf: shuffledAdvanced.prefix(remainingNeeded))
                }

                // 3. If still short, fill from remaining pool
                if categorySelected.count < takeCount {
                    let remainingNeeded = takeCount - categorySelected.count
                    let remainingPool = pool.filter { skill in
                        !categorySelected.contains(where: { $0.id == skill.id })
                    }
                    categorySelected.append(
                        contentsOf: remainingPool.shuffled().prefix(remainingNeeded))
                }
            }

            selectedSkills.append(contentsOf: categorySelected)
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
