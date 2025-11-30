import Combine
import CoreData
import Foundation
import SwiftUI

// MARK: - Category Metadata

/// Wrapper around RoutineDifficultyCategoryType that provides UI-specific metadata
/// Consolidates category information to avoid duplication with RoutineDifficultyCategoryType+Display
struct RoutineScriptCategory: Identifiable {
    let type: CheerCenter.RoutineDifficultyCategoryType

    var id: String { type.id }

    /// Display name for the category (matches RoutineDifficultyCategoryType.displayName)
    var name: String { type.displayName }

    /// Short name for compact displays
    var shortName: String {
        switch type {
        case .runningTumbling:
            return "RT"
        case .standingTumbling:
            return "ST"
        default:
            return type.displayName
        }
    }

    /// SF Symbol name for the category icon
    var symbolName: String { type.iconName }

    /// Accent color for the category
    var accentColor: Color { type.accentColor }

    init(type: RoutineDifficultyCategoryType) {
        self.type = type
    }

    /// Default set of categories that mirrors the user's tab sketch.
    /// Uses all available RoutineDifficultyCategoryType cases to ensure consistency.
    static let defaultSet: [RoutineScriptCategory] =
        RoutineDifficultyCategoryType.allCases.map { RoutineScriptCategory(type: $0) }
}

struct RoutineScriptCategoryTotal: Identifiable {
    let category: RoutineScriptCategory
    let total: Int

    var id: String { category.id }
}

// MARK: - View Model

@MainActor
final class RoutineScriptViewModel: ObservableObject {
    @Published var sections: [RoutineScriptSection] {
        didSet { persistAndSync() }
    }
    @Published var difficultyCategories: [RoutineDifficultyCategoryPlan] {
        didSet { persistAndSync() }
    }

    let categories: [RoutineScriptCategory]
    let teamLevel: Int

    var totalsByCategory: [RoutineScriptCategoryTotal] {
        categories.map { category in
            // Calculate totals from difficulty categories (skill groups) instead of sections
            let categoryType = category.type
            let total =
                difficultyCategories
                .first { $0.type == categoryType }
                .map { difficultyCategory in
                    // Sum up group counts from skill groups
                    difficultyCategory.skillGroups.reduce(0) { $0 + $1.participantCount }
                } ?? 0

            return RoutineScriptCategoryTotal(category: category, total: total)
        }
    }

    var totalPlannedSkills: Int {
        // Calculate total from difficulty categories (skill groups) instead of sections
        difficultyCategories.reduce(0) { total, category in
            total + category.skillGroups.reduce(0) { $0 + $1.participantCount }
        }
    }

    private let storeService: RoutineScriptStoreService
    private let syncService: RoutineScriptSyncService
    private let teamIdentifier: String
    private let team: Team
    private let coreDataService: BaseCoreDataService
    private var isBootstrapping = false
    private var observationTask: Task<Void, Never>?

    init(
        team: Team,
        store: RoutineScriptStore = .shared,
        categories: [RoutineScriptCategory] = RoutineScriptCategory.defaultSet,
        coreDataService: BaseCoreDataService? = nil
    ) {
        self.categories = categories
        self.teamLevel = Int(team.level)
        self.sections = []
        self.difficultyCategories = []
        self.teamIdentifier = RoutineScriptViewModel.identifier(for: team)
        self.team = team

        let context =
            coreDataService?.context ?? team.managedObjectContext
            ?? PersistenceController.shared.container.viewContext
        let effectiveCoreDataService = coreDataService ?? BaseCoreDataService(context: context)
        self.coreDataService = effectiveCoreDataService

        self.storeService = RoutineScriptStoreService(store: store)
        self.syncService = RoutineScriptSyncService(
            team: team, coreDataService: effectiveCoreDataService, mainContext: context)

        loadInitialData()
        setupBindings()
    }

    deinit {
        observationTask?.cancel()
    }

    // MARK: - Section Management

    func addSection(after sectionID: UUID? = nil) {
        let newSection = RoutineScriptSection(
            title: defaultSectionTitle,
            counts: defaultCountsDictionary()
        )

        if let sectionID = sectionID, let index = sections.firstIndex(where: { $0.id == sectionID })
        {
            sections.insert(newSection, at: index + 1)
        } else {
            sections.append(newSection)
        }
    }

    func removeSection(_ sectionID: UUID) {
        sections.removeAll { $0.id == sectionID }
    }

    func moveSectionUp(_ sectionID: UUID) {
        guard let index = sections.firstIndex(where: { $0.id == sectionID }), index > 0 else {
            return
        }
        sections.swapAt(index, index - 1)
    }

    func moveSectionDown(_ sectionID: UUID) {
        guard let index = sections.firstIndex(where: { $0.id == sectionID }),
            index < sections.count - 1
        else { return }
        sections.swapAt(index, index + 1)
    }

    /// Resets sections and difficulty categories to default values.
    /// Primarily used for testing. In production, users should manually adjust sections.
    func resetToDefaults() {
        sections = RoutineScriptViewModel.defaultSections(for: categories)
        difficultyCategories = UnitedDifficultyTemplate.defaultCategories()
    }

    /// Forces persistence of the current state.
    /// This is useful when nested property mutations don't trigger didSet on the array.
    func forcePersistence() {
        guard !isBootstrapping else { return }
        persistAndSync()
    }

    // MARK: - Development Auto-Fill Feature

    /// Temporary development feature: Auto-fills skills into routine and assigns athletes/stunt groups.
    /// This fills the routine based on difficulty categories and assigns team athletes to skills.
    /// Batches work into smaller chunks to prevent UI blocking and focus recursion issues.
    func autoFillRoutine() async {
        syncService.disableReverseSync()
        defer {
            syncService.enableReverseSync()
        }

        // First, reset the difficulty categories to the default template to ensure a full routine is populated.
        self.difficultyCategories = UnitedDifficultyTemplate.defaultCategories()

        do {
            // 1. Sync the plan to Core Data and wait for it to complete.
            // This returns the background context we should use for all subsequent work. The `await` is on the function itself.
            guard
                let backgroundContext = await syncService.syncToCoreData(
                    sections: sections, categories: difficultyCategories)
            else {
                AppLogger.error(
                    "Auto-fill: Failed to get background context from sync service.",
                    category: .business)
                return
            }

            // --- Optimization: Consolidate all data pre-fetching into a single background operation ---
            let teamObjectID = self.team.objectID  // Capture ID before entering background task
            let sectionsForBackground = self.sections
            let difficultyCategoriesForBackground = self.difficultyCategories

            let (workItems, athletes, sectionMap, initialSkills, initialStuntGroups, categoryMap) =
                try await backgroundContext.performAsync {
                    [weak self] () -> (
                        [(RoutineDifficultyCategoryPlan, SkillGroupEntry, String)],
                        [NSManagedObjectID], [String: Section], [Skill], [StuntGroup],
                        [String: NSManagedObject]
                    ) in
                    guard let self = self else {
                        throw NSError(
                            domain: "Autofill", code: 0,
                            userInfo: [NSLocalizedDescriptionKey: "ViewModel deallocated"])
                    }

                    // 1. Get Team and Routine
                    guard
                        let teamInContext = try backgroundContext.existingObject(with: teamObjectID)
                            as? Team
                    else {
                        throw NSError(
                            domain: "Autofill", code: 1,
                            userInfo: [
                                NSLocalizedDescriptionKey:
                                    "Failed to fetch team in background context"
                            ])
                    }
                    let routine = self.ensureRoutineExistsSync(
                        for: teamInContext, in: backgroundContext)

                    // 2. Fetch all data synchronously (inside performAsync closure)
                    let fetchedAthletes = try backgroundContext.fetch(
                        CoreDataRequestBuilder.createAthleteFetchRequest(
                            for: teamInContext, sortByName: true))
                    let athletes = fetchedAthletes.map { $0.objectID }
                    let existingSkills = try backgroundContext.fetch(
                        CoreDataRequestBuilder.createSkillFetchRequest(for: routine))
                    let existingStuntGroups = try backgroundContext.fetch(
                        CoreDataRequestBuilder.createStuntGroupFetchRequest(for: teamInContext))
                    let categories = try backgroundContext.fetch(
                        CoreDataRequestBuilder.create(
                            entityName: "Category",
                            predicate: NSPredicate(
                                format: "name IN %@",
                                difficultyCategoriesForBackground.map { $0.type.displayName })))

                    // 3. Prepare maps and work items
                    let categoryMap = Dictionary(
                        categories.compactMap { cat -> (String, NSManagedObject)? in
                            guard let name = cat.value(forKey: "name") as? String else {
                                return nil
                            }
                            return (name, cat)
                        }, uniquingKeysWith: { first, _ in first })

                    var workItems:
                        [(
                            categoryPlan: RoutineDifficultyCategoryPlan,
                            skillGroup: SkillGroupEntry, categoryName: String
                        )] = []
                    for categoryPlan in difficultyCategoriesForBackground {
                        let categoryName = categoryPlan.type.displayName
                        for skillGroup in categoryPlan.skillGroups
                        where !skillGroup.skillName.isEmpty && skillGroup.participantCount > 0 {
                            workItems.append(
                                (
                                    categoryPlan: categoryPlan, skillGroup: skillGroup,
                                    categoryName: categoryName
                                ))
                        }
                    }

                    let sectionMap = self.createSectionsIfNeeded(
                        routineID: routine.objectID, sections: sectionsForBackground,
                        context: backgroundContext)

                    return (
                        workItems, athletes, sectionMap, existingSkills, existingStuntGroups,
                        categoryMap
                    )
                }

            let batchSize = 10  // Process 10 skills at a time
            let delayBetweenBatches: UInt64 = 300_000_000  // 300ms delay to allow TeamManager debounce to work

            // --- Optimization: Pre-calculate starting indices ---
            var skillsByKey: [String: [Skill]] = Dictionary(grouping: initialSkills) {
                (skill: Skill) -> String in
                "\(skill.name ?? "")|\(skill.category?.name ?? "")"
            }
            var stuntGroupIndex = initialStuntGroups.count
            var athleteIndex = initialSkills.reduce(0) { count, skill in
                count + ((skill.athletes as? Set<Athlete>)?.count ?? 0)
            }

            // Process work items in batches
            guard !workItems.isEmpty else {
                AppLogger.info("Auto-fill: No work items to process", category: .business)
                return
            }

            let totalBatches = (workItems.count + batchSize - 1) / batchSize
            var currentBatch = 0

            for batchStart in stride(from: 0, to: workItems.count, by: batchSize) {
                currentBatch += 1
                let batchEnd = min(batchStart + batchSize, workItems.count)
                let batch = Array(workItems[batchStart..<batchEnd])

                guard !batch.isEmpty else { continue }

                AppLogger.info(
                    "Auto-fill: Processing batch \(currentBatch)/\(totalBatches)",
                    category: .business)
                // Pass pre-fetched data and indices to the batch processor.
                let (updatedSkills, updatedStuntIndex, updatedAthleteIndex) =
                    try await processAutofillBatch(
                        batch,
                        sections: sectionsForBackground,
                        athletes: athletes,
                        categoryMap: categoryMap,
                        sectionMap: sectionMap,
                        skillsByKey: &skillsByKey,
                        stuntGroupIndex: &stuntGroupIndex,
                        athleteIndex: &athleteIndex,
                        using: backgroundContext
                    )

                // Update the state for the next batch
                skillsByKey = updatedSkills
                stuntGroupIndex = updatedStuntIndex
                athleteIndex = updatedAthleteIndex

                // Delay between batches to allow UI updates and TeamManager debounce to settle
                // Skip delay after the last batch
                if currentBatch < totalBatches {
                    try? await Task.sleep(nanoseconds: delayBetweenBatches)
                }
            }

            // Final delay to let all Core Data observers and UI updates settle
            AppLogger.info("Auto-fill: Waiting for UI to settle...", category: .ui)
            try? await Task.sleep(nanoseconds: 500_000_000)  // 500ms final delay

            AppLogger.info(
                "Auto-fill: Completed filling routine with skills and assignments",
                category: .business)
        } catch {
            CoreDataErrorLogger.log(error, context: "Auto-fill")
        }
    }

    /// Process a batch of autofill work items
    private func processAutofillBatch(
        _ batch: [(
            categoryPlan: RoutineDifficultyCategoryPlan, skillGroup: SkillGroupEntry,
            categoryName: String
        )],
        sections: [RoutineScriptSection],
        athletes: [NSManagedObjectID],
        categoryMap: [String: NSManagedObject],
        sectionMap: [String: Section],
        skillsByKey: inout [String: [Skill]],
        stuntGroupIndex: inout Int,
        athleteIndex: inout Int,
        using backgroundContext: NSManagedObjectContext
    ) async throws -> (skills: [String: [Skill]], stuntIndex: Int, athleteIndex: Int) {
        // Capture initial values before the escaping closure to avoid capturing inout parameters
        let initialSkillsByKey = skillsByKey
        let initialStuntGroupIndex = stuntGroupIndex
        let initialAthleteIndex = athleteIndex

        let result = try await backgroundContext.performAsync {
            [weak self] () -> (skills: [String: [Skill]], stuntIndex: Int, athleteIndex: Int) in
            guard let self = self else {
                throw NSError(
                    domain: "Autofill", code: 0,
                    userInfo: [NSLocalizedDescriptionKey: "ViewModel deallocated"])
            }

            guard
                let teamInContext = try? backgroundContext.existingObject(with: self.team.objectID)
                    as? Team,
                let routine = teamInContext.routine
            else {  // This should be a throwing error
                throw NSError(
                    domain: "Autofill", code: 1,
                    userInfo: [NSLocalizedDescriptionKey: "Failed to fetch team or routine"])
            }

            let stuntAssignmentService = SkillStuntAssignmentService(context: backgroundContext)

            // Use captured values instead of inout parameters
            var localSkillsByKey = initialSkillsByKey
            var localStuntGroupIndex = initialStuntGroupIndex
            var localAthleteIndex = initialAthleteIndex

            for workItem in batch {
                let skillKey = "\(workItem.skillGroup.skillName)|\(workItem.categoryName)"
                let isStuntOrToss = stuntAssignmentService.isStuntOrTossSkill(
                    workItem.skillGroup.skillName)

                // 1. Create any missing skills for the current work item.
                self.createMissingSkillsSync(
                    for: workItem,
                    skillKey: skillKey,
                    isStuntOrToss: isStuntOrToss,
                    routine: routine,
                    teamInContext: teamInContext,
                    athletes: athletes,
                    categoryMap: categoryMap,
                    sectionMap: sectionMap,
                    sections: sections,
                    skillsByKey: &localSkillsByKey,
                    stuntGroupIndex: &localStuntGroupIndex,
                    athleteIndex: &localAthleteIndex,
                    in: backgroundContext
                )

                // 2. Ensure all existing skills for this group have assignments.
                self.ensureAssignmentsForExistingSkillsSync(
                    for: workItem,
                    skillKey: skillKey,
                    isStuntOrToss: isStuntOrToss,
                    teamInContext: teamInContext,
                    athletes: athletes,
                    skillsByKey: localSkillsByKey,
                    stuntGroupIndex: &localStuntGroupIndex,
                    athleteIndex: &localAthleteIndex,
                    in: backgroundContext
                )
            }

            // Save changes after the batch is processed
            if backgroundContext.hasChanges {
                try backgroundContext.save()
            }
            return (localSkillsByKey, localStuntGroupIndex, localAthleteIndex)
        }

        // Update the inout parameters with the results
        skillsByKey = result.skills
        stuntGroupIndex = result.stuntIndex
        athleteIndex = result.athleteIndex

        return result
    }

    // MARK: - Auto-fill Helper Functions

    /// Creates and assigns a new StuntGroup for a skill. Made internal for testing.
    func createAndAssignStuntGroup(
        for skill: Skill, skillName: String, team: Team, athletes: [NSManagedObjectID],
        stuntGroupIndex: inout Int, in context: NSManagedObjectContext
    ) {
        let stuntGroup = StuntGroup(context: context)
        stuntGroup.id = UUID()
        stuntGroup.name = "\(skillName) Group \(stuntGroupIndex + 1)"
        stuntGroup.createdDate = Date()
        stuntGroup.team = team

        // Assign athletes to positions, distributing them across groups
        let roles: [StuntRole] = [.flyer, .mainBase, .sideBase, .spotter, .frontSpot]
        for (index, role) in roles.enumerated() {
            guard !athletes.isEmpty else { break }
            let athleteIndexForPosition = (stuntGroupIndex * roles.count + index) % athletes.count
            let athlete = context.object(with: athletes[athleteIndexForPosition]) as? Athlete

            switch role {
            case .flyer: stuntGroup.flyer = athlete
            case .mainBase: stuntGroup.mainBase = athlete
            case .sideBase: stuntGroup.sideBase = athlete
            case .spotter: stuntGroup.spotter = athlete
            case .frontSpot: stuntGroup.frontSpot = athlete
            }
        }

        skill.addToStuntGroups(stuntGroup)
        stuntGroupIndex += 1
    }

    /// Assigns a group of individual athletes to a non-stunt skill. Made internal for testing.
    func assignAthletes(
        to skill: Skill, groupCount: Int, athletes: [NSManagedObjectID], athleteIndex: inout Int,
        in context: NSManagedObjectContext
    ) {
        guard !athletes.isEmpty else { return }
        let athletesPerSkill = max(1, athletes.count / max(1, groupCount))
        let startIndex = athleteIndex
        let endIndex = min(startIndex + athletesPerSkill, athletes.count)

        for i in startIndex..<endIndex {
            let athlete = context.object(with: athletes[i % athletes.count]) as! Athlete
            skill.addToAthletes(athlete)
        }
        athleteIndex = endIndex
    }

    /// Creates a new `Skill` entity and configures its basic properties. Made internal for testing.
    func createNewSkill(
        for workItem: (
            categoryPlan: RoutineDifficultyCategoryPlan, skillGroup: SkillGroupEntry,
            categoryName: String
        ),
        routine: Routine,
        category: NSManagedObject?,
        sectionMap: [String: Section],
        sections: [RoutineScriptSection],
        in context: NSManagedObjectContext
    ) -> Skill {
        let skill = Skill(context: context)
        skill.id = UUID()
        skill.name = workItem.skillGroup.skillName
        skill.difficulty = "Level \(self.teamLevel)"
        skill.routine = routine
        skill.isSequence = false
        skill.isSpecialized = false
        skill.sectionName = sections.first?.title ?? "Section 1"
        skill.sectionOrder = 1

        if let category = category {
            skill.setValue(category, forKey: "category")
        }

        if let sectionName = skill.sectionName, let section = sectionMap[sectionName] {
            skill.section = section
            skill.sectionOrder = section.order
        }
        return skill
    }

    /// Ensures a routine exists for the given team. Made internal for testing.
    func ensureRoutineExists(for team: Team, in context: NSManagedObjectContext) async -> Routine {
        if let existingRoutine = team.routine {
            // Capture objectID before async operation to avoid Sendable issues
            let routineObjectID = existingRoutine.objectID
            // Get routine in the background context
            return
                (try? await context.performAsync {
                    try context.existingObject(with: routineObjectID) as? Routine
                })
                ?? {
                    let newRoutine = Routine(context: context)
                    newRoutine.id = UUID()
                    newRoutine.createdDate = Date()
                    newRoutine.team = team
                    return newRoutine
                }()
        } else {
            let newRoutine = Routine(context: context)
            newRoutine.id = UUID()
            newRoutine.createdDate = Date()
            newRoutine.team = team
            return newRoutine
        }
    }

    /// Synchronous helper for use inside perform blocks where async closures aren't accepted.
    func ensureRoutineExistsSync(for team: Team, in context: NSManagedObjectContext) -> Routine {
        if let existingRoutine = team.routine {
            // Try to get the routine in the provided context synchronously; if it fails, create a new one.
            if let routineInContext = try? context.existingObject(with: existingRoutine.objectID)
                as? Routine
            {
                return routineInContext
            } else {
                let newRoutine = Routine(context: context)
                newRoutine.id = UUID()
                newRoutine.createdDate = Date()
                newRoutine.team = team
                return newRoutine
            }
        } else {
            let newRoutine = Routine(context: context)
            newRoutine.id = UUID()
            newRoutine.createdDate = Date()
            newRoutine.team = team
            return newRoutine
        }
    }

    private func createSectionsIfNeeded(
        routineID: NSManagedObjectID, sections: [RoutineScriptSection],
        context: NSManagedObjectContext
    ) -> [String: Section] {
        var sectionMap: [String: Section] = [:]
        guard let routine = try? context.existingObject(with: routineID) as? Routine else {
            AppLogger.error(
                "Auto-fill: Could not find routine in context to create sections.",
                category: .coreData)
            return [:]
        }

        // Fetch existing sections in this context
        if let existingSections = routine.sections as? Set<Section> {
            for section in existingSections {
                if let name = section.name,
                    let sectionInContext = try? context.existingObject(with: section.objectID)
                        as? Section
                {
                    sectionMap[name] = sectionInContext
                }
            }
        }

        // Create or update sections
        for (index, scriptSection) in sections.enumerated() {
            let sectionOrder = Int16(index + 1)
            let sectionName = scriptSection.title.trimmingCharacters(in: .whitespacesAndNewlines)

            guard !sectionName.isEmpty else { continue }

            if sectionMap[sectionName] == nil {
                let newSection = Section(context: context)
                newSection.id = UUID()
                newSection.name = sectionName
                newSection.order = sectionOrder
                // Ensure routine is set (required relationship)
                newSection.routine = routine
                sectionMap[sectionName] = newSection
                AppLogger.info(
                    "Auto-fill: Created section '\(sectionName)' with order \(sectionOrder)",
                    category: .coreData)
            } else {
                sectionMap[sectionName]?.order = sectionOrder
            }
        }

        return sectionMap
    }

    private func fetchCategory(named name: String, in context: NSManagedObjectContext) throws
        -> NSManagedObject?
    {
        let request = NSFetchRequest<NSManagedObject>(entityName: "Category")
        request.predicate = NSPredicate(format: "name == %@", name)
        return try context.fetch(request).first
    }

    // MARK: - Private Helpers

    private func loadInitialData() {
        isBootstrapping = true
        sections = storeService.loadStoredSections(
            for: teamIdentifier, defaultCategories: categories)
        difficultyCategories = storeService.loadStoredDifficultyCategories(for: teamIdentifier)

        // If we have no sections (or just default empty ones) and no difficulty plan,
        // try to sync from Core Data to catch any pre-seeded data.
        let hasRealData = !sections.isEmpty && sections.contains { $0.totalCount > 0 }

        if !hasRealData {
            Task {
                // Keep isBootstrapping = true while syncing to prevent persistAndSync from overwriting Core Data
                await syncService.syncFromCoreData()
                self.isBootstrapping = false
            }
        } else {
            isBootstrapping = false
        }
    }

    private func setupBindings() {
        observationTask = Task { [weak self] in
            guard let self = self else { return }
            for await (updatedSections, updatedCategories) in self.syncService.scriptDidUpdate {
                guard !Task.isCancelled else { break }
                self.isBootstrapping = true
                self.sections = updatedSections
                self.difficultyCategories = updatedCategories
                self.isBootstrapping = false
            }
        }
    }

    private func persistAndSync() {
        guard !isBootstrapping else { return }
        storeService.save(sections: sections, for: teamIdentifier)
        storeService.save(categories: difficultyCategories, for: teamIdentifier)
        Task {
            _ = await syncService.syncToCoreData(
                sections: sections, categories: difficultyCategories)
        }
    }

    private func defaultCountsDictionary() -> [String: Int] {
        categories.reduce(into: [:]) { partialResult, category in
            partialResult[category.name] = 0
        }
    }

    private var defaultSectionTitle: String {
        let base = SkillSectionService.commonSections[
            sections.count % SkillSectionService.commonSections.count]
        return base
    }

    private static func defaultSections(for categories: [RoutineScriptCategory])
        -> [RoutineScriptSection]
    {
        let emptyCounts = categories.reduce(into: [:]) { result, category in
            result[category.name] = 0
        }

        return SkillSectionService.commonSections.map { title in
            RoutineScriptSection(title: title, counts: emptyCounts)
        }
    }

    static func identifier(for team: Team) -> String {
        if let explicitID = team.id?.uuidString {
            return explicitID
        }
        return team.objectID.uriRepresentation().absoluteString
    }

    // MARK: - Auto-fill Batch Processing Helpers

    /// Synchronous version for use inside perform blocks
    func createMissingSkillsSync(
        for workItem: (
            categoryPlan: RoutineDifficultyCategoryPlan, skillGroup: SkillGroupEntry,
            categoryName: String
        ),
        skillKey: String,
        isStuntOrToss: Bool,
        routine: Routine,
        teamInContext: Team,
        athletes: [NSManagedObjectID],
        categoryMap: [String: NSManagedObject],
        sectionMap: [String: Section],
        sections: [RoutineScriptSection],
        skillsByKey: inout [String: [Skill]],
        stuntGroupIndex: inout Int,
        athleteIndex: inout Int,
        in context: NSManagedObjectContext
    ) {
        var existingSkillsForGroup = skillsByKey[skillKey] ?? []
        let category = categoryMap[workItem.categoryName]

        // Adjust target count for stunts/tosses since participantCount represents total athletes, not groups
        // For stunt/toss skills: participantCount is total athletes (e.g., 20 athletes)
        // We need to convert to number of skill instances (groups): 20 athletes ÷ 4 athletes/group = 5 skills
        var targetSkillCount = workItem.skillGroup.participantCount
        if isStuntOrToss {
            // Each stunt group typically has 4-5 athletes (flyer, main base, side base, spotter, front spot)
            // Conservative estimate: 4 athletes per group ensures we have enough skills
            targetSkillCount = max(1, targetSkillCount / 4)
            AppLogger.info(
                "Auto-fill: Converting \(workItem.skillGroup.participantCount) athletes to \(targetSkillCount) skill instances for '\(workItem.skillGroup.skillName)'",
                category: .business)
        }

        while existingSkillsForGroup.count < targetSkillCount {
            let skill = createNewSkill(
                for: workItem, routine: routine, category: category, sectionMap: sectionMap,
                sections: sections, in: context)

            if isStuntOrToss {
                createAndAssignStuntGroup(
                    for: skill, skillName: workItem.skillGroup.skillName, team: teamInContext,
                    athletes: athletes, stuntGroupIndex: &stuntGroupIndex, in: context)
                AppLogger.info(
                    "Auto-fill: Created stunt skill '\(workItem.skillGroup.skillName)' with stunt group",
                    category: .business)
            } else {
                assignAthletes(
                    to: skill, groupCount: workItem.skillGroup.participantCount,
                    athletes: athletes,
                    athleteIndex: &athleteIndex, in: context)
            }

            existingSkillsForGroup.append(skill)
            skillsByKey[skillKey] = existingSkillsForGroup
        }
    }

    /// Synchronous version for use inside perform blocks
    func ensureAssignmentsForExistingSkillsSync(
        for workItem: (
            categoryPlan: RoutineDifficultyCategoryPlan, skillGroup: SkillGroupEntry,
            categoryName: String
        ),
        skillKey: String,
        isStuntOrToss: Bool,
        teamInContext: Team,
        athletes: [NSManagedObjectID],
        skillsByKey: [String: [Skill]],
        stuntGroupIndex: inout Int,
        athleteIndex: inout Int,
        in context: NSManagedObjectContext
    ) {
        guard let skillsForGroup = skillsByKey[skillKey] else { return }

        for skill in skillsForGroup {
            if isStuntOrToss {
                if let stuntGroups = skill.stuntGroups as? Set<StuntGroup>, stuntGroups.isEmpty {
                    AppLogger.warning(
                        "Auto-fill: Found stunt/toss skill '\(skill.name ?? "unknown")' with no stunt groups, adding one",
                        category: .business)
                    createAndAssignStuntGroup(
                        for: skill, skillName: workItem.skillGroup.skillName, team: teamInContext,
                        athletes: athletes, stuntGroupIndex: &stuntGroupIndex, in: context)
                }
            } else {
                if let skillAthletes = skill.athletes as? Set<Athlete>, skillAthletes.isEmpty {
                    AppLogger.warning(
                        "Auto-fill: Found individual skill '\(skill.name ?? "unknown")' with no athletes, assigning",
                        category: .business)
                    assignAthletes(
                        to: skill, groupCount: workItem.skillGroup.participantCount,
                        athletes: athletes,
                        athleteIndex: &athleteIndex, in: context)
                }
            }
        }
    }
}
