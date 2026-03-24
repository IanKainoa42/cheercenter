import CheerRulesKit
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
    // Team level
    public var teamLevel: Int = 6
    // Stunt section specifications
    var eliteStuntGroups: Int = 4  // groups performing elite stunt skill (max participation)
    var additionalEliteStuntGroups: Int = 3  // additional groups for extra elite stunt skills
    // Standing tumbling specifications
    var eliteStandingTumblingAthletes: Int = 7
    var advancedStandingTumblingAthletes: Int = 6
    // Basket toss specifications
    var basketTossStuntGroups: Int = 2
    // Running tumbling specifications22
    var eliteRunningTumblingAthletes: Int = 7
    var advancedRunningTumblingSkills: Int = 5
    // Jump specifications
    var jumpAthletes: Int = 12
    // Pyramid specifications
    var pyramidStuntGroups: Int = 4

    public init() {}
}

/// Protocol for loading skills, allowing for mocking in tests
public protocol SkillsLoader: Sendable {
    func getAllSkills() async throws -> [OfficialSkill]
    func getSkillsForLevel(_ level: Int) async -> [OfficialSkill]
    func clearCache() async

    // Skill Classification Methods
    func isStuntSkill(_ skill: OfficialSkill) -> Bool
    func isTossSkill(_ skill: OfficialSkill) -> Bool
    func isJumpSkill(_ skill: OfficialSkill) -> Bool
    func isRunningTumblingSkill(_ skill: OfficialSkill) -> Bool
}

// Extend OfficialSkillsData to conform to SkillsLoader
extension OfficialSkillsData: SkillsLoader {}

/// Service responsible for seeding fake data for testing purposes.
@MainActor
public final class SeedingService {
    private let context: NSManagedObjectContext
    private let coreDataService: BaseCoreDataService
    private let config: SeedingConfig
    private let skillsLoader: SkillsLoader

    public init(
        context: NSManagedObjectContext, config: SeedingConfig = SeedingConfig(),
        skillsLoader: SkillsLoader = OfficialSkillsData.shared
    ) {
        self.context = context
        self.coreDataService = BaseCoreDataService(context: context)
        self.config = config
        self.skillsLoader = skillsLoader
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
        await skillsLoader.clearCache()

        // We need skills to seed the routine.
        // Use the team level from the configuration
        let level = config.teamLevel
        let officialSkills = await skillsLoader.getSkillsForLevel(level)

        // AppLogger is in Logger.swift - using coreData convenience method
        AppLogger.coreData(
            "Seeding: Starting clean-up of existing data...", level: AppLogger.Level.info)

        AppLogger.coreData(
            "Seeding: SeedingService.performSeeding started", level: AppLogger.Level.info)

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
                team.name = "Demo Team"
                team.level = Int16(self.config.teamLevel)
                team.createdDate = Date()

                createdTeamID = team.id

                // 2. Create Athletes with fake names
                var athletes: [Athlete] = []
                let fakeNames = [
                    "Emma Johnson", "Sophia Williams", "Olivia Martinez", "Ava Brown",
                    "Isabella Garcia", "Mia Davis", "Charlotte Miller", "Amelia Wilson",
                    "Harper Moore", "Evelyn Taylor", "Abigail Anderson", "Emily Thomas",
                    "Elizabeth Jackson", "Mila White", "Ella Harris", "Avery Martin",
                    "Sofia Thompson", "Camila Robinson", "Aria Clark", "Scarlett Lewis",
                    "Victoria Lee", "Madison Walker", "Luna Hall", "Grace Young",
                ].shuffled()

                for i in 0..<self.config.athleteCount {
                    let athlete = Athlete(context: backgroundContext)
                    athlete.id = UUID()
                    let fullName = fakeNames[i % fakeNames.count]
                    athlete.name = fullName

                    // Parse name into first and last components
                    let parsed = AthleteNameFormatter.parseName(fullName)
                    athlete.firstName = parsed.first
                    athlete.lastName = parsed.last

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
                var sectionOrderCounter: Int16 = 1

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
                var categoryCache: [String: CheerCenter.SkillCategory] = [:]

                // Section‑specific seeding based on the user‑provided configuration
                self.seedStuntSection(
                    context: backgroundContext,
                    routine: routine,
                    skills: officialSkills,
                    athletes: athletes,
                    stuntGroups: stuntGroups,
                    categoryCache: &categoryCache,
                    sectionCache: sectionCache)
                self.seedStandingTumblingSection(
                    context: backgroundContext,
                    routine: routine,
                    skills: officialSkills,
                    athletes: athletes,
                    categoryCache: &categoryCache,
                    sectionCache: sectionCache)
                self.seedRunningTumblingSection(
                    context: backgroundContext,
                    routine: routine,
                    skills: officialSkills,
                    athletes: athletes,
                    categoryCache: &categoryCache,
                    sectionCache: sectionCache)
                self.seedBasketTossSection(
                    context: backgroundContext,
                    routine: routine,
                    skills: officialSkills,
                    athletes: athletes,
                    stuntGroups: stuntGroups,
                    categoryCache: &categoryCache,
                    sectionCache: sectionCache)
                self.seedJumpSection(
                    context: backgroundContext,
                    routine: routine,
                    skills: officialSkills,
                    athletes: athletes,
                    categoryCache: &categoryCache,
                    sectionCache: sectionCache)
                self.seedPyramidSection(
                    context: backgroundContext,
                    routine: routine,
                    skills: officialSkills,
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

        // Seed practice sessions with run-thru data
        try await seedPracticeSessions(teamID: id)

        return id
    }

    private func createSkill(
        context: NSManagedObjectContext,
        officialSkill: OfficialSkill,
        routine: Routine,
        categoryCache: inout [String: CheerCenter.SkillCategory],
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
        let category: CheerCenter.SkillCategory

        if let cached = categoryCache[categoryName] {
            category = cached
        } else {
            // Try to fetch existing category
            let request: NSFetchRequest<CheerCenter.SkillCategory> = CheerCenter.SkillCategory.fetchRequest()
            request.predicate = NSPredicate(format: "name == %@", categoryName)

            if let existing = (try? context.fetch(request))?.first {
                category = existing
            } else {
                // Create new category if not found
                let newSkillCategory = CheerCenter.SkillCategory(context: context)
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
                "Stunts - Combinations/Other",
                "Stunts - Dismount",
            ],
            "Standing Tumbling": ["Standing Tumbling"],
            "Running Tumbling": ["Running Tumbling"],
            "Jumps": ["Standing Tumbling"],  // Jumps are often listed under Standing Tumbling
            "Tosses": ["Tosses"],
            "Pyramids": ["Pyramid"],
        ]

        // Group skills by their actual category
        let skillsBySkillCategory = Dictionary(grouping: skills) { $0.category }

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
                        !categorySelected.contains { $0.id == skill.id }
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

    // MARK: - Participation Threshold Helpers

    /// Calculate participation thresholds based on team size
    /// Uses percentage-based calculations: MAJORITY (50%+), MOST (60%+), MAX (100%)
    private func calculateParticipationThresholds(teamSize: Int) -> (
        majority: Int, most: Int, max: Int
    ) {
        let majority = Int(ceil(Double(teamSize) * 0.5)) + 1  // 50% + 1
        let most = Int(ceil(Double(teamSize) * 0.6))  // 60%
        let max = teamSize  // 100%
        return (majority, most, max)
    }

    /// Calculate group participation thresholds based on team size
    /// Uses UnitedBuildingRubric for group-based categories
    private func calculateGroupThresholds(teamSize: Int, totalGroups: Int) -> (
        majority: Int, most: Int, max: Int
    ) {
        if let row = UnitedBuildingRubric.row(forAthleteCount: teamSize) {
            return (row.majorityGroups, row.mostGroups, row.maxGroups)
        }
        // Fallback: calculate based on percentages
        let majority = Int(ceil(Double(totalGroups) * 0.5)) + 1
        let most = Int(ceil(Double(totalGroups) * 0.6))
        let max = totalGroups
        return (majority, most, max)
    }

    // MARK: - Section Seeding Implementation

    private func seedStuntSection(
        context: NSManagedObjectContext,
        routine: Routine,
        skills: [OfficialSkill],
        athletes: [Athlete],
        stuntGroups: [StuntGroup],
        categoryCache: inout [String: CheerCenter.SkillCategory],
        sectionCache: [String: Section]
    ) {
        let eliteStuntSkills = skills.filter {
            skillsLoader.isStuntSkill($0)
                && $0.difficulty.localizedCaseInsensitiveContains("Elite")
        }.shuffled()

        guard !eliteStuntSkills.isEmpty, eliteStuntSkills.count >= 4 else { return }

        let groupThresholds = calculateGroupThresholds(
            teamSize: athletes.count, totalGroups: stuntGroups.count)

        // Bare minimum: 4 different Elite level-appropriate stunts
        // At least 1 must be performed by MAX groups for MP bonus
        // Others need MAJORITY groups for difficulty/DoD

        // 1. First skill: MAX groups perform 1 Elite stunt (for MP bonus of 0.7)
        let primarySkill = createSkill(
            context: context, officialSkill: eliteStuntSkills[0], routine: routine,
            categoryCache: &categoryCache, sectionCache: sectionCache)
        // Assign to all groups (MAX)
        for group in stuntGroups {
            primarySkill.addToStuntGroups(group)
        }

        // 2. Three more Elite stunts performed by MAJORITY groups (for difficulty/DoD)
        for i in 1..<min(4, eliteStuntSkills.count) {
            let skill = createSkill(
                context: context, officialSkill: eliteStuntSkills[i], routine: routine,
                categoryCache: &categoryCache, sectionCache: sectionCache)
            // Assign to MAJORITY groups
            let selectedGroups = Array(stuntGroups.shuffled().prefix(groupThresholds.majority))
            for group in selectedGroups {
                skill.addToStuntGroups(group)
            }
        }
    }

    private func seedStandingTumblingSection(
        context: NSManagedObjectContext,
        routine: Routine,
        skills: [OfficialSkill],
        athletes: [Athlete],
        categoryCache: inout [String: CheerCenter.SkillCategory],
        sectionCache: [String: Section]
    ) {
        let standingTumblingSkills = skills.filter {
            $0.category.contains("Standing Tumbling")
                && !skillsLoader.isJumpSkill($0)
        }

        let thresholds = calculateParticipationThresholds(teamSize: athletes.count)

        // Bare minimum: 2 standing tumbling skills
        // 1. Elite skill performed by MOST (covers difficulty and Skill B DoD)
        if let eliteSkill = standingTumblingSkills.first(where: {
            $0.difficulty.localizedCaseInsensitiveContains("Elite")
        }) {
            let skill = createSkill(
                context: context, officialSkill: eliteSkill, routine: routine,
                categoryCache: &categoryCache, sectionCache: sectionCache)
            let selectedAthletes = Array(athletes.shuffled().prefix(thresholds.most))
            for athlete in selectedAthletes {
                skill.addToAthletes(athlete)
            }
        }

        // 2. Advanced/Elite skill performed by MAJORITY (covers Skill A DoD)
        if let advancedSkill = standingTumblingSkills.first(where: {
            $0.difficulty.localizedCaseInsensitiveContains("Advanced")
                || $0.difficulty.localizedCaseInsensitiveContains("Elite")
        }) {
            let skill = createSkill(
                context: context, officialSkill: advancedSkill, routine: routine,
                categoryCache: &categoryCache, sectionCache: sectionCache)
            let selectedAthletes = Array(athletes.shuffled().prefix(thresholds.majority))
            for athlete in selectedAthletes {
                skill.addToAthletes(athlete)
            }
        }
    }

    private func seedBasketTossSection(
        context: NSManagedObjectContext,
        routine: Routine,
        skills: [OfficialSkill],
        athletes: [Athlete],
        stuntGroups: [StuntGroup],
        categoryCache: inout [String: CheerCenter.SkillCategory],
        sectionCache: [String: Section]
    ) {
        let tossSkills = skills.filter { skillsLoader.isTossSkill($0) }

        guard !tossSkills.isEmpty else { return }

        // Bare minimum: 1 level-appropriate toss skill in same section, performed by MAJORITY groups
        // For tosses, MAJORITY is typically 2+ groups

        let groupThresholds: Int
        if let tossRow = UnitedBuildingRubric.tossRow(forAthleteCount: athletes.count) {
            groupThresholds = tossRow.majorityGroups
        } else {
            // Fallback: calculate based on percentage
            groupThresholds = Int(ceil(Double(stuntGroups.count) * 0.5)) + 1
        }

        if let tossSkill = tossSkills.first {
            let skill = createSkill(
                context: context, officialSkill: tossSkill, routine: routine,
                categoryCache: &categoryCache, sectionCache: sectionCache)
            // Assign to MAJORITY groups (ensures same section since all go to "Basket Tosses")
            let selectedGroups = Array(stuntGroups.shuffled().prefix(max(2, groupThresholds)))
            for group in selectedGroups {
                skill.addToStuntGroups(group)
            }
        }
    }

    private func seedRunningTumblingSection(
        context: NSManagedObjectContext,
        routine: Routine,
        skills: [OfficialSkill],
        athletes: [Athlete],
        categoryCache: inout [String: CheerCenter.SkillCategory],
        sectionCache: [String: Section]
    ) {
        let runningTumblingSkills = skills.filter {
            skillsLoader.isRunningTumblingSkill($0)
        }

        let thresholds = calculateParticipationThresholds(teamSize: athletes.count)

        // Bare minimum: 24 running tumbling skills total
        // 15 Elite skills by MOST athletes (covers difficulty and DoD)
        // 9 Advanced skills by remaining athletes (covers MP to reach MAX)

        let shuffledAthletes = athletes.shuffled()
        let eliteAthletes = Array(shuffledAthletes.prefix(thresholds.most))  // MOST athletes for Elite
        let remainingAthletes = Array(shuffledAthletes.dropFirst(thresholds.most))  // Remaining for Advanced

        // 1. Create 1 Elite running tumbling skill performed by MOST athletes (covers difficulty and DoD)
        let eliteSkills = runningTumblingSkills.filter {
            $0.difficulty.localizedCaseInsensitiveContains("Elite")
        }

        if let eliteSkill = eliteSkills.first {
            let skill = createSkill(
                context: context, officialSkill: eliteSkill, routine: routine,
                categoryCache: &categoryCache, sectionCache: sectionCache)
            // Assign to MOST athletes
            for athlete in eliteAthletes {
                skill.addToAthletes(athlete)
            }
        }

        // 2. Create 1 Advanced running tumbling skill performed by remaining athletes (to reach MAX)
        let advancedSkills = runningTumblingSkills.filter {
            $0.difficulty.localizedCaseInsensitiveContains("Advanced")
        }

        if let advancedSkill = advancedSkills.first, !remainingAthletes.isEmpty {
            let skill = createSkill(
                context: context, officialSkill: advancedSkill, routine: routine,
                categoryCache: &categoryCache, sectionCache: sectionCache)
            // Assign to all remaining athletes to ensure MAX participation (all 24 athletes)
            for athlete in remainingAthletes {
                skill.addToAthletes(athlete)
            }
        }
    }

    private func seedJumpSection(
        context: NSManagedObjectContext,
        routine: Routine,
        skills: [OfficialSkill],
        athletes: [Athlete],
        categoryCache: inout [String: CheerCenter.SkillCategory],
        sectionCache: [String: Section]
    ) {
        let jumpSkills = skills.filter {
            skillsLoader.isJumpSkill($0)
        }.shuffled()

        guard jumpSkills.count >= 3 else { return }

        let thresholds = calculateParticipationThresholds(teamSize: athletes.count)

        // Bare minimum: 3 jump skills
        // Option A: 3 different level-appropriate jumps by MAJORITY
        // We'll use Option A for simplicity

        let shuffledAthletes = athletes.shuffled()
        let majorityAthletes = Array(shuffledAthletes.prefix(thresholds.majority))

        // Create 3 different jump skills, each performed by MAJORITY athletes
        for i in 0..<min(3, jumpSkills.count) {
            let skill = createSkill(
                context: context, officialSkill: jumpSkills[i], routine: routine,
                categoryCache: &categoryCache, sectionCache: sectionCache)
            for athlete in majorityAthletes {
                skill.addToAthletes(athlete)
            }
        }

        // Set up JumpBlockConfiguration for proper jump scoring
        // Use standard jumps with variety (2+ different types) for max score
        let standardJumps = JumpOptions.standardJumps.shuffled()
        let jump1 = standardJumps[0]  // e.g., "Toe Touch"
        let jump2 = standardJumps[1]  // e.g., "Pike Jump" (different for variety)
        let jump3 = standardJumps[0]  // Can repeat one for triple

        let jumpConfig = JumpBlockConfiguration(
            blockType: .triple,
            jump1: jump1,
            jump2: jump2,
            jump3: jump3
        )
        routine.jumpBlockConfiguration = jumpConfig

        AppLogger.coreData(
            "Seeding: Configured jump block - \(jumpConfig.blockType.rawValue) with variety: \(jumpConfig.hasVariety)",
            level: AppLogger.Level.info)
    }

    private func seedPyramidSection(
        context: NSManagedObjectContext,
        routine: Routine,
        skills: [OfficialSkill],
        stuntGroups: [StuntGroup],
        categoryCache: inout [String: CheerCenter.SkillCategory],
        sectionCache: [String: Section]
    ) {
        let pyramidSkills = skills.filter { $0.category.contains("Pyramid") }.shuffled()

        guard pyramidSkills.count >= 4 else { return }

        // Bare minimum: 4 level-appropriate pyramid skills
        // This reaches the high range (3.6-4.0)
        // Note: 30 total skills is a suggestion for maximum 4.0, but 4 level-appropriate is the minimum

        let groupThresholds = calculateGroupThresholds(
            teamSize: stuntGroups.count * 4, totalGroups: stuntGroups.count)

        // Create 4 level-appropriate pyramid skills, each performed by MAJORITY groups
        for i in 0..<min(4, pyramidSkills.count) {
            let skill = createSkill(
                context: context, officialSkill: pyramidSkills[i], routine: routine,
                categoryCache: &categoryCache, sectionCache: sectionCache)
            // Assign to MAJORITY groups
            let selectedGroups = Array(stuntGroups.shuffled().prefix(groupThresholds.majority))
            for group in selectedGroups {
                skill.addToStuntGroups(group)
            }
        }
    }

    // MARK: - Practice Session Seeding

    /// Seeds run-thrus with random skill failures
    private func seedPracticeSessions(teamID: UUID) async throws {
        try await coreDataService.performInBackgroundAndSave { backgroundContext in
            let teamRequest: NSFetchRequest<Team> = Team.fetchRequest()
            teamRequest.predicate = NSPredicate(format: "id == %@", teamID as CVarArg)
            guard let team = try? backgroundContext.fetch(teamRequest).first,
                let routine = team.routine,
                let routineSkills = routine.skills as? Set<Skill>,
                !routineSkills.isEmpty
            else { return }

            let skills = Array(routineSkills)

            // Create 8-12 run-thrus over past 2 weeks
            let runThruCount = Int.random(in: 8...12)

            for i in 0..<runThruCount {
                let session = PracticeSession(context: backgroundContext)
                session.id = UUID()
                session.date = Date().addingTimeInterval(
                    -Double(i) * 24 * 60 * 60 * Double.random(in: 1...2))
                session.team = team
                session.routine = routine
                session.focus = "Full Out"

                // Each run-thru: all skills attempted, randomly pick 0-3 skills that fail
                let failedSkillCount = Int.random(in: 0...3)
                let failedSkills = Set(skills.shuffled().prefix(failedSkillCount))

                for skill in skills {
                    let didFail = failedSkills.contains(skill)
                    self.createPerformancesForSkill(
                        skill: skill,
                        session: session,
                        didFail: didFail,
                        context: backgroundContext
                    )
                }
            }
        }
    }

    /// Creates performance records for a skill in a run-thru
    private func createPerformancesForSkill(
        skill: Skill,
        session: PracticeSession,
        didFail: Bool,
        context: NSManagedObjectContext
    ) {
        let isGroupSkill = (skill.stuntGroups as? Set<StuntGroup>)?.isEmpty == false

        if isGroupSkill {
            // Group skill - create performance per stunt group
            guard let groups = skill.stuntGroups as? Set<StuntGroup> else { return }
            for group in groups {
                let performance = SkillPerformance(context: context)
                performance.id = UUID()
                performance.session = session
                performance.skill = skill
                performance.skillNameSnapshot = skill.name
                performance.stuntGroup = group

                if didFail {
                    let faultType =
                        [PerformanceStatus.buildingBobble, .buildingFall, .majorBuildingFall]
                        .randomElement() ?? .buildingBobble
                    performance.status = faultType.rawValue
                    performance.deductionValue = faultType.recommendedDeduction
                } else {
                    performance.status = PerformanceStatus.hit.rawValue
                    performance.deductionValue = 0
                }
            }
        } else {
            // Individual skill - create performance per assigned athlete
            guard let athletes = skill.athletes as? Set<Athlete>, !athletes.isEmpty else {
                // No athletes assigned - create one generic performance
                let performance = SkillPerformance(context: context)
                performance.id = UUID()
                performance.session = session
                performance.skill = skill
                performance.skillNameSnapshot = skill.name
                performance.status =
                    didFail
                    ? PerformanceStatus.athleteFall.rawValue : PerformanceStatus.hit.rawValue
                performance.deductionValue = didFail ? 0.5 : 0
                return
            }

            for athlete in athletes {
                let performance = SkillPerformance(context: context)
                performance.id = UUID()
                performance.session = session
                performance.skill = skill
                performance.skillNameSnapshot = skill.name
                performance.athlete = athlete
                performance.athleteNameSnapshot = athlete.name

                if didFail {
                    let faultType =
                        [PerformanceStatus.athleteFall, .majorAthleteFall].randomElement()
                        ?? .athleteFall
                    performance.status = faultType.rawValue
                    performance.deductionValue = faultType.recommendedDeduction
                } else {
                    performance.status = PerformanceStatus.hit.rawValue
                    performance.deductionValue = 0
                }
            }
        }
    }
}
