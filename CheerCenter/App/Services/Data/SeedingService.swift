import Combine
import CoreData
import Foundation

// Note: SwiftUI removed to avoid collision between SwiftUI.Section and CoreData Section entity

/// Configuration for the seeding process.
public struct SeedingConfig {
    // Team size (number of athletes)
    public var athleteCount: Int = 16
    // Number of stunt groups (each group has 4 athletes)
    public var stuntGroupCount: Int = 4
    // Stunt section specifications
    var eliteStuntGroups: Int = 4  // groups performing elite stunt skill (max participation)
    var additionalEliteStuntGroups: Int = 3  // additional groups for extra elite stunt skills
    // Standing tumbling specifications
    var eliteStandingTumblingAthletes: Int = 7
    var advancedStandingTumblingAthletes: Int = 6
    // Basket toss specifications
    var basketTossStuntGroups: Int = 2
    // Running tumbling specifications
    var eliteRunningTumblingAthletes: Int = 7
    var advancedRunningTumblingSkills: Int = 5
    // Jump specifications
    var jumpAthletes: Int = 12
    // Pyramid specifications
    var pyramidStuntGroups: Int = 4

    public init() {}
}

/// Service responsible for seeding fake data for testing purposes.
@MainActor
public final class SeedingService {
    private let context: NSManagedObjectContext
    private let coreDataService: BaseCoreDataService
    private let config: SeedingConfig

    public init(context: NSManagedObjectContext, config: SeedingConfig = SeedingConfig()) {
        self.context = context
        self.coreDataService = BaseCoreDataService(context: context)
        self.config = config
    }

    /// Seeds a fake team with 20 athletes and a maxed-out routine.
    func seedFakeTeam() async throws {
        _ = try await performSeeding()
    }

    // Helper to fetch skills and then run the seeding
    // swiftlint:disable:next function_body_length
    func performSeeding() async throws -> UUID {
        // 5. Fetch Official Skills
        // Clear cache to ensure we get fresh data (especially if fallback logic changed)
        await OfficialSkillsData.shared.clearCache()

        // We need skills to seed the routine.
        // For now, we'll just get Level 6 skills as a default since we don't have a team level yet
        // In a real app, we'd use the team's actual level
        let level = 6
        let officialSkills = await OfficialSkillsData.shared.getSkillsForLevel(level)

        // AppLogger is in Logger.swift - using coreData convenience method
        AppLogger.coreData(
            "Seeding: Starting clean-up of existing data...", level: AppLogger.Level.info)

        // Wipe existing teams to ensure clean state
        try await coreDataService.performInBackgroundAndSave { backgroundContext in
            let teamRequest: NSFetchRequest<NSFetchRequestResult> = Team.fetchRequest()
            let deleteRequest = NSBatchDeleteRequest(fetchRequest: teamRequest)
            _ = try? backgroundContext.execute(deleteRequest)
        }

        AppLogger.coreData(
            "Seeding: Fetched \(officialSkills.count) skills for level \(level)",
            level: AppLogger.Level.info)

        // Filter for high difficulty skills (Elite/Advanced)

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
                let athleteNames = (0..<self.config.athleteCount).map { index -> String in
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
                for i in 0..<self.config.stuntGroupCount {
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
                var categoryCache: [String: SkillCategory] = [:]

                // Section‑specific seeding based on the user‑provided configuration
                self.seedStuntSection(
                    context: backgroundContext,
                    routine: routine,
                    athletes: athletes,
                    stuntGroups: stuntGroups,
                    categoryCache: &categoryCache,
                    sectionCache: sectionCache)
                self.seedStandingTumblingSection(
                    context: backgroundContext,
                    routine: routine,
                    athletes: athletes,
                    categoryCache: &categoryCache,
                    sectionCache: sectionCache)
                self.seedRunningTumblingSection(
                    context: backgroundContext,
                    routine: routine,
                    athletes: athletes,
                    categoryCache: &categoryCache,
                    sectionCache: sectionCache)
                self.seedBasketTossSection(
                    context: backgroundContext,
                    routine: routine,
                    athletes: athletes,
                    stuntGroups: stuntGroups,
                    categoryCache: &categoryCache,
                    sectionCache: sectionCache)
                self.seedJumpSection(
                    context: backgroundContext,
                    routine: routine,
                    athletes: athletes,
                    categoryCache: &categoryCache,
                    sectionCache: sectionCache)
                self.seedPyramidSection(
                    context: backgroundContext,
                    routine: routine,
                    stuntGroups: stuntGroups,
                    categoryCache: &categoryCache,
                    sectionCache: sectionCache)
            }
        } catch {
            let nsError = error as NSError
            if let detailedErrors = nsError.userInfo[NSDetailedErrorsKey] as? [NSError] {
                for detailedError in detailedErrors {
                    AppLogger.coreData(
                        "Validation Error: \(detailedError.localizedDescription)",
                        level: AppLogger.Level.error)
                    if let keys = detailedError.userInfo[NSValidationKeyErrorKey] {
                        AppLogger.coreData("Invalid Key: \(keys)", level: AppLogger.Level.error)
                    }
                }
            } else {
                AppLogger.coreData(
                    "Seeding Error: \(nsError.localizedDescription)", level: AppLogger.Level.error)
                if let validationError = nsError.userInfo[NSLocalizedDescriptionKey] {
                    AppLogger.coreData(
                        "Failure Reason: \(validationError)", level: AppLogger.Level.info)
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
        categoryCache: inout [String: SkillCategory],
        sectionCache: [String: Section]
    ) -> Skill {
        let skill = Skill(context: context)
        skill.id = UUID()
        skill.definitionId = UUID()  // Standardized identity for RoutineScriptView grouping
        skill.name = officialSkill.name
        skill.difficulty = officialSkill.difficulty

        // Set required scalar properties
        skill.isSequence = false
        skill.isSpecialized = false
        skill.sectionOrder = 0

        // Handle SkillCategory Relationship
        let categoryName = officialSkill.category
        let category: SkillCategory

        if let cached = categoryCache[categoryName] {
            category = cached
        } else {
            // Try to fetch existing category
            let request: NSFetchRequest<SkillCategory> = SkillCategory.fetchRequest()
            request.predicate = NSPredicate(format: "name == %@", categoryName)

            if let existing = (try? context.fetch(request))?.first {
                category = existing
            } else {
                // Create new category if not found
                let newSkillCategory = SkillCategory(context: context)
                newSkillCategory.id = UUID()
                newSkillCategory.name = categoryName
                newSkillCategory.displayOrder = 0
                newSkillCategory.isMainCategory = true
                category = newSkillCategory
            }
            categoryCache[categoryName] = category
        }

        skill.category = category
        skill.routine = routine

        // Handle Section Relationship
        let targetSectionName = self.sectionName(for: categoryName, skillName: officialSkill.name)

        if let section = sectionCache[targetSectionName] {
            skill.section = section
            skill.sectionName = targetSectionName
            // RoutineScriptSyncService uses sectionOrder for grouping in the script view
            skill.sectionOrder = section.order
        } else {
            // CRITICAL SCRIPT FIX:
            // If the section name mapping fails, default to "Opening Stunt"
            AppLogger.coreData(
                "Seeding: Invalid section map '\(targetSectionName)' for category '\(categoryName)'. Defaulting to Opening Stunt.",
                level: AppLogger.Level.error)

            if let fallbackSection = sectionCache["Opening Stunt"] {
                skill.section = fallbackSection
                skill.sectionName = "Opening Stunt"
                skill.sectionOrder = fallbackSection.order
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
        let totalAthletes = availableAthletes.count
        let totalGroups = availableGroups.count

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
                targetCount = (Double.random(in: 0...1) < 0.7) ? totalGroups : (totalGroups - 1)
            } else {
                // Advanced/Level Appropriate
                // Range: 3 to 5 groups
                targetCount = Int.random(in: 3...totalGroups)
            }

            // Ensure bounds
            targetCount = max(1, min(targetCount, totalGroups))

            let selectedGroups = Array(availableGroups.shuffled().prefix(targetCount))
            for group in selectedGroups {
                skill.addToStuntGroups(group)
            }

            AppLogger.coreData(
                "Seeding: Assigned \(targetCount) groups to '\(skill.name ?? "")' (Stunt-like)",
                level: AppLogger.Level.info)

        } else if isStandingTumbling || isRunningTumbling || isJump {
            // Individual Skill Logic
            // Majority (50%+1) = 11 (for 20)
            // Most (75%) = 15 (for 20)
            // Full = 20

            var minCount = 11  // Default Majority
            let maxCount = totalAthletes

            if difficulty.localizedCaseInsensitiveContains("Elite") {
                // Elite Tumbling needs "Most" (75%)
                minCount = Int(ceil(Double(totalAthletes) * 0.75))
            } else {
                // Advanced needs "Majority" (50% + 1)
                minCount = Int(ceil(Double(totalAthletes) * 0.5)) + 1
            }

            // Apply Noise: Randomize between valid min and max
            let targetCount = Int.random(in: minCount...maxCount)

            let selectedAthletes = Array(availableAthletes.shuffled().prefix(targetCount))
            for athlete in selectedAthletes {
                skill.addToAthletes(athlete)
            }

            AppLogger.coreData(
                "Seeding: Assigned \(targetCount) athletes to '\(skill.name ?? "")' (Individual)",
                level: AppLogger.Level.info)
        } else {
            // Fallback for unknown types (e.g. catch-alls): Assign Full Team
            for athlete in availableAthletes {
                skill.addToAthletes(athlete)
            }
            AppLogger.coreData(
                "Seeding: Fallback assignment used for '\(skill.name ?? "")'",
                level: AppLogger.Level.warning)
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
        let skillsBySkillCategory = Dictionary(grouping: skills, by: { $0.category })

        for (broadSkillCategory, specificCategories) in categoryMapping {
            var pool: [OfficialSkill] = []

            // Collect all skills for this broad category
            for specificSkillCategory in specificCategories {
                // Robust matching: Check for exact match, then try case-insensitive/trimmed match
                if let categorySkills = skillsBySkillCategory[specificSkillCategory] {
                    pool.append(contentsOf: categorySkills)
                } else {
                    // Fallback: search for keys that match when normalized
                    let normalizedTarget = specificSkillCategory.trimmingCharacters(
                        in: .whitespacesAndNewlines
                    ).lowercased()
                    for (key, val) in skillsBySkillCategory {
                        let normalizedKey = key.trimmingCharacters(in: .whitespacesAndNewlines)
                            .lowercased()
                        if normalizedKey == normalizedTarget {
                            pool.append(contentsOf: val)
                        }
                    }
                }
            }

            // Special filtering for Jumps
            if broadSkillCategory == "Jumps" {
                pool = pool.filter { $0.name.localizedCaseInsensitiveContains("Jump") }
            } else if broadSkillCategory == "Standing Tumbling" {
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

            if broadSkillCategory == "Standing Tumbling" {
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
                if broadSkillCategory == "Stunts" {
                    takeCount = 8
                } else if broadSkillCategory == "Running Tumbling" {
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

    private func sectionName(for category: String, skillName: String = "") -> String {
        let normalizedSkillCategory = category.lowercased()
        let normalizedSkill = skillName.lowercased()

        if normalizedSkill.contains("jump") { return "Jumps" }
        if normalizedSkillCategory.contains("standing tumbling") { return "Standing Tumbling" }
        if normalizedSkillCategory.contains("running tumbling")
            || normalizedSkillCategory.contains("tumbling")
        {
            return "Running Tumbling"
        }

        if normalizedSkillCategory.contains("stunt") { return "Opening Stunt" }
        if normalizedSkillCategory.contains("toss") { return "Basket Tosses" }
        if normalizedSkillCategory.contains("pyramid") { return "Pyramid" }

        return "Opening Stunt"
    }

    // MARK: - Section Seeding Implementation

    private func seedStuntSection(
        context: NSManagedObjectContext,
        routine: Routine,
        athletes: [Athlete],
        stuntGroups: [StuntGroup],
        categoryCache: inout [String: SkillCategory],
        sectionCache: [String: Section]
    ) {
        let skillsForLevel = OfficialSkillsData.level6WorldsSkillsFallback
        let eliteStuntSkills = skillsForLevel.filter {
            $0.category.contains("Stunts")
                && $0.difficulty.localizedCaseInsensitiveContains("Elite")
        }.shuffled()

        guard !eliteStuntSkills.isEmpty else { return }

        // 1. 4 stunt groups perform 1 elite level skill (max participation & DoD driver)
        let primarySkill = createSkill(
            context: context, officialSkill: eliteStuntSkills[0], routine: routine,
            categoryCache: &categoryCache, sectionCache: sectionCache)
        for group in stuntGroups.prefix(4) {
            primarySkill.addToStuntGroups(group)
        }

        // 2. 3 stunt groups perform 3 more elite level skills to max out stunt difficulty
        for i in 1...min(3, eliteStuntSkills.count - 1) {
            let skill = createSkill(
                context: context, officialSkill: eliteStuntSkills[i], routine: routine,
                categoryCache: &categoryCache, sectionCache: sectionCache)
            for group in stuntGroups.shuffled().prefix(3) {
                skill.addToStuntGroups(group)
            }
        }
    }

    private func seedStandingTumblingSection(
        context: NSManagedObjectContext,
        routine: Routine,
        athletes: [Athlete],
        categoryCache: inout [String: SkillCategory],
        sectionCache: [String: Section]
    ) {
        let skillsForLevel = OfficialSkillsData.level6WorldsSkillsFallback
        let standingTumblingSkills = skillsForLevel.filter {
            $0.category.contains("Standing Tumbling")
        }

        // 1. 7 athletes perform an elite standing tumbling pass
        if let eliteSkill = standingTumblingSkills.first(where: {
            $0.difficulty.localizedCaseInsensitiveContains("Elite")
        }) {
            let skill = createSkill(
                context: context, officialSkill: eliteSkill, routine: routine,
                categoryCache: &categoryCache, sectionCache: sectionCache)
            for athlete in athletes.shuffled().prefix(7) {
                skill.addToAthletes(athlete)
            }
        }

        // 2. 6 athletes perform an advanced level appropriate standing tumbling pass
        if let advancedSkill = standingTumblingSkills.first(where: {
            $0.difficulty.localizedCaseInsensitiveContains("Advanced")
        }) {
            let skill = createSkill(
                context: context, officialSkill: advancedSkill, routine: routine,
                categoryCache: &categoryCache, sectionCache: sectionCache)
            // Can reuse a couple of athletes - we just shuffle and take 6 which might overlap
            for athlete in athletes.shuffled().prefix(6) {
                skill.addToAthletes(athlete)
            }
        }
    }

    private func seedBasketTossSection(
        context: NSManagedObjectContext,
        routine: Routine,
        athletes: [Athlete],
        stuntGroups: [StuntGroup],
        categoryCache: inout [String: SkillCategory],
        sectionCache: [String: Section]
    ) {
        let skillsForLevel = OfficialSkillsData.level6WorldsSkillsFallback
        let tossSkills = skillsForLevel.filter { $0.category.contains("Tosses") }

        // 2 stunt groups performing a level appropriate toss skill
        if let tossSkill = tossSkills.first {
            let skill = createSkill(
                context: context, officialSkill: tossSkill, routine: routine,
                categoryCache: &categoryCache, sectionCache: sectionCache)
            for group in stuntGroups.shuffled().prefix(2) {
                skill.addToStuntGroups(group)
            }
        }
    }

    private func seedRunningTumblingSection(
        context: NSManagedObjectContext,
        routine: Routine,
        athletes: [Athlete],
        categoryCache: inout [String: SkillCategory],
        sectionCache: [String: Section]
    ) {
        let skillsForLevel = OfficialSkillsData.level6WorldsSkillsFallback
        let runningTumblingSkills = skillsForLevel.filter { $0.category.contains("Tumbling") }

        // 1. 7 athletes perform an elite level appropriate skill (RUNNING TUMBLING DoD)
        if let eliteSkill = runningTumblingSkills.first(where: {
            $0.difficulty.localizedCaseInsensitiveContains("Elite")
        }) {
            let skill = createSkill(
                context: context, officialSkill: eliteSkill, routine: routine,
                categoryCache: &categoryCache, sectionCache: sectionCache)
            for athlete in athletes.shuffled().prefix(7) {
                skill.addToAthletes(athlete)
            }
        }

        // 2. 5 more advanced running tumbling skills to finish Max Participation Driver
        let advancedSkills = runningTumblingSkills.filter {
            $0.difficulty.localizedCaseInsensitiveContains("Advanced")
        }.shuffled()

        for i in 0..<min(5, advancedSkills.count) {
            let skill = createSkill(
                context: context, officialSkill: advancedSkills[i], routine: routine,
                categoryCache: &categoryCache, sectionCache: sectionCache)
            // Just assign to 1 athlete each to count towards participation total if needed
            if let athlete = athletes.shuffled().first {
                skill.addToAthletes(athlete)
            }
        }
    }

    private func seedJumpSection(
        context: NSManagedObjectContext,
        routine: Routine,
        athletes: [Athlete],
        categoryCache: inout [String: SkillCategory],
        sectionCache: [String: Section]
    ) {
        // 12 athletes perform the jump section
        let skillsForLevel = OfficialSkillsData.level6WorldsSkillsFallback
        if let jumpSkill = skillsForLevel.first(where: {
            $0.name.localizedCaseInsensitiveContains("Jump")
        }) {
            let skill = createSkill(
                context: context, officialSkill: jumpSkill, routine: routine,
                categoryCache: &categoryCache, sectionCache: sectionCache)
            for athlete in athletes.shuffled().prefix(12) {
                skill.addToAthletes(athlete)
            }
        }
    }

    private func seedPyramidSection(
        context: NSManagedObjectContext,
        routine: Routine,
        stuntGroups: [StuntGroup],
        categoryCache: inout [String: SkillCategory],
        sectionCache: [String: Section]
    ) {
        // 4 stunt groups performing 4 pyramid skills
        let skillsForLevel = OfficialSkillsData.level6WorldsSkillsFallback
        let pyramidSkills = skillsForLevel.filter { $0.category.contains("Pyramid") }.shuffled()

        for i in 0..<min(4, pyramidSkills.count) {
            let skill = createSkill(
                context: context, officialSkill: pyramidSkills[i], routine: routine,
                categoryCache: &categoryCache, sectionCache: sectionCache)
            for group in stuntGroups.prefix(4) {
                skill.addToStuntGroups(group)
            }
        }
    }

}
