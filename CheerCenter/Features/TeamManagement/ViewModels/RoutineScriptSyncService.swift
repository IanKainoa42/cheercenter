import Combine
import CoreData
import Foundation

/// A service that synchronizes the `RoutineScriptViewModel` state with Core Data entities (`Routine`, `Skill`, `Section`).
@MainActor
final class RoutineScriptSyncService {
    /// Stream of updates when Core Data changes require the script to be reloaded.
    let scriptDidUpdate: AsyncStream<([RoutineScriptSection], [RoutineDifficultyCategoryPlan])>

    // MARK: - Core Data Entity Name Constants
    private enum EntityName {
        static let category = "Category"
        static let skill = "Skill"
        static let section = "Section"
    }

    private enum AttributeName {
        static let name = "name"
        static let category = "category"
    }

    private let team: Team
    private let coreDataService: BaseCoreDataService
    private let mainContext: NSManagedObjectContext
    private var isSyncing = false
    private var isSyncingToCoreData = false
    private var debounceTask: Task<Void, Never>?
    private var continuation:
        AsyncStream<([RoutineScriptSection], [RoutineDifficultyCategoryPlan])>.Continuation?

    private static let skillGroupCategoryTypes: Set<RoutineDifficultyCategoryType> = [
        .stunts, .tosses, .pyramid, .standingTumbling, .runningTumbling, .jumps,
    ]

    private static let syncDebounceInterval: UInt64 = 500_000_000  // 500ms
    private static let syncCompletionDelay: UInt64 = 100_000_000  // 100ms

    init(team: Team, coreDataService: BaseCoreDataService, mainContext: NSManagedObjectContext) {
        self.team = team
        self.coreDataService = coreDataService
        self.mainContext = mainContext

        // Create AsyncStream for script updates
        var continuation:
            AsyncStream<([RoutineScriptSection], [RoutineDifficultyCategoryPlan])>.Continuation?
        self.scriptDidUpdate = AsyncStream(
            ([RoutineScriptSection], [RoutineDifficultyCategoryPlan]).self
        ) { continuation = $0 }
        self.continuation = continuation

        setupCoreDataObservers()
        performIdentityMigration()
    }

    private func performIdentityMigration() {
        Task {
            do {
                try await coreDataService.performInBackgroundAndSave {
                    [weak self] (context: NSManagedObjectContext) in
                    guard let self = self else { return }

                    // Fetch team in background context
                    guard
                        let teamInContext = try context.existingObject(with: self.team.objectID)
                            as? Team,
                        let routine = teamInContext.routine
                    else { return }

                    // Fetch all skills for the team's routine with nil definitionId
                    let request = NSFetchRequest<Skill>(entityName: EntityName.skill)
                    request.predicate = NSPredicate(
                        format: "routine == %@ AND definitionId == nil", routine)
                    let skills = try context.fetch(request)

                    guard !skills.isEmpty else { return }

                    // Group by name + category (legacy identity)
                    let groupedSkills = Dictionary(
                        grouping: skills,
                        by: { skill -> String in
                            "\(skill.name ?? "")|\(skill.category?.name ?? "")"
                        })

                    // Assign new definition UUID to each group
                    for (_, group) in groupedSkills {
                        let newDefinitionId = UUID()
                        for skill in group {
                            skill.definitionId = newDefinitionId
                        }
                    }
                }
            } catch {
                CoreDataErrorLogger.log(error, context: "Identity Migration")
            }
        }
    }

    deinit {
        debounceTask?.cancel()
        continuation?.finish()
    }

    // MARK: - Sync Control

    /// Temporarily disable reverse sync to prevent observers from syncing back during bulk operations.
    /// Call `enableReverseSync()` when the operation is complete.
    func disableReverseSync() {
        isSyncingToCoreData = true
    }

    /// Re-enable reverse sync after a bulk operation completes.
    func enableReverseSync() {
        isSyncingToCoreData = false
    }

    // MARK: - Sync to Core Data

    func syncToCoreData(
        sections: [RoutineScriptSection], categories: [RoutineDifficultyCategoryPlan]
    ) async -> NSManagedObjectContext? {
        guard !isSyncing else { return nil }
        isSyncing = true
        isSyncingToCoreData = true  // Disable reverse sync before starting

        var usedContext: NSManagedObjectContext?
        do {
            try await coreDataService.performInBackgroundAndSave {
                [weak self] (context: NSManagedObjectContext) in
                usedContext = context  // Capture the context
                guard let self = self,
                    let teamInContext = try context.existingObject(with: self.team.objectID)
                        as? Team
                else {
                    throw NSError(
                        domain: "RoutineScriptSyncService", code: -1,
                        userInfo: [
                            NSLocalizedDescriptionKey: "Failed to fetch team in background context"
                        ])
                }
                let routine = self.ensureRoutineExists(for: teamInContext, in: context)
                let sectionMap = self.syncSectionsToRoutine(
                    routine: routine, sections: sections, context: context)
                self.syncDifficultyCategoriesToSkills(
                    routine: routine, team: teamInContext, categories: categories,
                    sections: sections, sectionMap: sectionMap, context: context)
            }
        } catch { CoreDataErrorLogger.log(error, context: "syncToCoreData") }
        // Clean up state after the async operation is complete.
        // This replaces the problematic defer block.
        do {
            try await Task.sleep(nanoseconds: Self.syncCompletionDelay)
        } catch {
            // Task was cancelled, which is fine.
        }
        isSyncingToCoreData = false
        isSyncing = false

        return usedContext
    }

    private func ensureRoutineExists(for team: Team, in context: NSManagedObjectContext) -> Routine
    {
        if let existingRoutine = team.routine,
            let routineInContext = try? context.existingObject(with: existingRoutine.objectID)
                as? Routine
        {
            return routineInContext
        }

        // Create a new routine if none exists or if existing one couldn't be fetched
        let newRoutine = Routine(context: context)
        newRoutine.id = UUID()
        newRoutine.createdDate = Date()
        newRoutine.team = team
        return newRoutine
    }

    private func syncDifficultyCategoriesToSkills(
        routine: Routine, team: Team, categories: [RoutineDifficultyCategoryPlan],
        sections: [RoutineScriptSection], sectionMap: [String: Section],
        context: NSManagedObjectContext
    ) {
        // Fetch existing skills and categories
        let existingSkills = fetchExistingSkills(for: routine, in: context)
        let categoryMap = fetchCategoriesMap(for: categories, in: context)

        // Group skills by definitionId (preferred) or fallback to name|category key
        let existingSkillsById = Dictionary(grouping: existingSkills) { skill in
            skill.definitionId
        }
        
        // Also keep key-based map for legacy fallback/migration support
        let existingSkillsByKey = groupSkillsByKey(existingSkills)
        
        var unmatchedSkills: Set<Skill> = Set(existingSkills)
        var matchedSkillsById: [UUID: [Skill]] = [:]

        // 1. Process Skill Groups (Stunts, Tosses, etc.)
        for categoryPlan in categories {
            let categoryName = categoryPlan.type.displayName
            
            for skillGroup in categoryPlan.skillGroups where !skillGroup.skillName.isEmpty {
                var matched: [Skill] = []
                
                // Try to match by definitionId first (Robust Identity)
                if let definitionId = skillGroup.definitionId,
                   let candidates = existingSkillsById[definitionId] {
                    matched = candidates
                } 
                // Fallback to name-based matching (Legacy Support)
                else {
                    let skillKey = "\(skillGroup.skillName)|\(categoryName)"
                    if let candidates = existingSkillsByKey[skillKey] {
                        matched = candidates
                    }
                }
                
                // Track matched skills and remove from unmatched set
                if let definitionId = skillGroup.definitionId {
                    matchedSkillsById[definitionId] = matched
                }
                
                for skill in matched {
                    unmatchedSkills.remove(skill)
                    
                    // Update skill properties if they changed (Rename/Move)
                    if skill.name != skillGroup.skillName {
                        skill.name = skillGroup.skillName
                    }
                    // Ensure definitionId is set if it was missing (Migration on the fly)
                    if skill.definitionId == nil {
                        skill.definitionId = skillGroup.definitionId
                    }
                }
                
                // Handle Quantity Adjustments (Create/Delete instances)
                let currentCount = matched.count
                let targetCount = skillGroup.participantCount
                
                if currentCount < targetCount {
                    // Create needed instances
                    let needed = targetCount - currentCount
                    let category = categoryMap[categoryName]
                    createSkills(
                        count: needed,
                        name: skillGroup.skillName,
                        definitionId: skillGroup.definitionId,
                        category: category,
                        routine: routine,
                        teamLevel: Int(team.level),
                        sections: sections,
                        sectionMap: sectionMap,
                        context: context
                    )
                } else if currentCount > targetCount {
                    // Remove excess instances
                    let excess = currentCount - targetCount
                    for i in 0..<excess {
                        let skillToDelete = matched[i]
                        context.delete(skillToDelete)
                        unmatchedSkills.remove(skillToDelete) // Ensure we don't double delete
                    }
                }
            }
            
            // 2. Process Skill Slots (Tumbling, etc.)
            for slot in categoryPlan.skillSlots where !slot.skillName.isEmpty {
                // Logic for slots is similar but target count is always 1 per slot
                // Note: Slots currently don't use definitionId in the same way as groups in the original plan,
                // but we should eventually extend ID tracking to slots too. 
                // For now, we rely on name matching for slots or simple creation.
                
                let skillKey = "\(slot.skillName)|\(categoryName)"
                var matched: [Skill] = []
                
                // Simple name based matching for slots as they are individual entries usually
                if let candidates = existingSkillsByKey[skillKey], !candidates.isEmpty {
                     // Just grab one that hasn't been claimed yet? 
                     // The existing logic lumped them by key. We'll stick to legacy key matching for slots 
                     // until slots also get definition IDs in the persistent store fully.
                     // BUT, if we can find one in unmatchedSkills that matches name/category, use it.
                     
                     if let candidate = unmatchedSkills.first(where: { 
                         $0.name == slot.skillName && $0.category?.name == categoryName 
                     }) {
                         matched = [candidate]
                         unmatchedSkills.remove(candidate)
                     }
                }
                
                if matched.isEmpty {
                     let category = categoryMap[categoryName]
                     createSkills(
                        count: 1,
                        name: slot.skillName,
                        definitionId: UUID(), // Slots might need their own ID persistence strategy later
                        category: category,
                        routine: routine,
                        teamLevel: Int(team.level),
                        sections: sections,
                        sectionMap: sectionMap,
                        context: context
                     )
                }
            }
        }
        
        // Remove completely unmatched skills (Deleted from UI)
        removeUnmatchedSkills(unmatchedSkills, in: context)
    }
    
    // Updated Helper to create skills with definitionId
    private func createSkills(
        count: Int,
        name: String,
        definitionId: UUID?,
        category: Category?,
        routine: Routine,
        teamLevel: Int,
        sections: [RoutineScriptSection],
        sectionMap: [String: Section],
        context: NSManagedObjectContext
    ) {
        for i in 0..<count {
            // Distribute across sections - simple round robin for now or default
            // In a real scenario, we might want to be smarter about section assignment
            let sectionIndex = i % max(sections.count, 1)
            let targetSection = sections.isEmpty ? nil : sections[max(0, sectionIndex)]
            
            createSkill(
                name: name,
                definitionId: definitionId,
                routine: routine,
                teamLevel: teamLevel,
                category: category,
                section: targetSection,
                sectionMap: sectionMap,
                context: context
            )
        }
    }


    // MARK: - Skill Sync Helper Functions

    private func fetchExistingSkills(for routine: Routine, in context: NSManagedObjectContext)
        -> [Skill]
    {
        (routine.skills as? Set<Skill> ?? []).compactMap { skill -> Skill? in
            try? context.existingObject(with: skill.objectID) as? Skill
        }
    }

    private func fetchCategoriesMap(
        for categories: [RoutineDifficultyCategoryPlan], in context: NSManagedObjectContext
    ) -> [String: Category] {
        let allCategoryNames = categories.map { $0.type.displayName }
        let categoryRequest = NSFetchRequest<Category>(entityName: EntityName.category)
        categoryRequest.predicate = NSPredicate(
            format: "\(AttributeName.name) IN %@", allCategoryNames)
        let allCategories = (try? context.fetch(categoryRequest)) ?? []
        return Dictionary(
            allCategories.compactMap { category -> (String, Category)? in
                guard let name = category.name else {
                    return nil
                }
                return (name, category)
            }, uniquingKeysWith: { (first, _) in first })
    }

    private func buildExpectedSkillCounts(from categories: [RoutineDifficultyCategoryPlan])
        -> [String: Int]
    {
        var expectedSkillCounts: [String: Int] = [:]

        for categoryPlan in categories {
            let categoryName = categoryPlan.type.displayName

            // Handle skill groups (stunts, tosses, pyramid, etc.)
            for skillGroup in categoryPlan.skillGroups
            where !skillGroup.skillName.isEmpty && skillGroup.participantCount > 0 {
                let skillKey = "\(skillGroup.skillName)|\(categoryName)"
                expectedSkillCounts[skillKey, default: 0] += skillGroup.participantCount
            }

            // Handle skill slots
            for slot in categoryPlan.skillSlots where !slot.skillName.isEmpty {
                let skillKey = "\(slot.skillName)|\(categoryName)"
                expectedSkillCounts[skillKey, default: 0] += 1
            }
        }

        return expectedSkillCounts
    }

    private func groupSkillsByKey(_ skills: [Skill]) -> [String: [Skill]] {
        // Note: Skills have a UUID `id` attribute, but since we're syncing FROM the view model TO Core Data,
        // we don't have UUID tracking in the view model. Therefore, we rely on key-based matching.
        // LIMITATION: If a skill's name changes, it will be treated as a new skill and the old one deleted.
        // This is a known limitation of the current reconciliation approach. To use UUID-based matching,
        // the view model would need to track skill UUIDs, which would require architectural changes.
        var existingSkillsByKey: [String: [Skill]] = [:]

        for skill in skills {
            let skillKey = "\(skill.name ?? "")|\(skill.category?.name ?? "")"
            existingSkillsByKey[skillKey, default: []].append(skill)
        }

        return existingSkillsByKey
    }

    private func matchSkillsToExpected(
        existingSkillsByKey: [String: [Skill]],
        expectedSkillCounts: [String: Int],
        allExistingSkills: [Skill]
    ) -> (matched: [String: [Skill]], unmatched: Set<Skill>) {
        var matchedSkillsByKey: [String: [Skill]] = [:]
        var unmatchedSkills: Set<Skill> = Set(allExistingSkills)

        // Match existing skills by key (name|category)
        for (skillKey, expectedCount) in expectedSkillCounts {
            var matched: [Skill] = []

            // Find existing skills that match this key
            if let candidates = existingSkillsByKey[skillKey] {
                // Take up to expectedCount skills
                let toMatch = min(expectedCount, candidates.count)
                matched = Array(candidates.prefix(toMatch))

                // Remove matched skills from unmatched set
                for skill in matched {
                    unmatchedSkills.remove(skill)
                }
            }

            matchedSkillsByKey[skillKey] = matched
        }

        return (matchedSkillsByKey, unmatchedSkills)
    }

    private func removeUnmatchedSkills(
        _ unmatchedSkills: Set<Skill>, in context: NSManagedObjectContext
    ) {
        for unmatchedSkill in unmatchedSkills {
            context.delete(unmatchedSkill)
        }
    }

    private func calculateSkillsToCreate(
        matchedSkillsByKey: [String: [Skill]],
        expectedSkillCounts: [String: Int],
        categoryMap: [String: Category],
        sections: [RoutineScriptSection]
    ) -> [(name: String, category: Category?, sectionIndex: Int)] {
        var skillsToCreate: [(name: String, category: Category?, sectionIndex: Int)] = []
        var sectionIndexCounter = 0

        for (skillKey, expectedCount) in expectedSkillCounts {
            let matched = matchedSkillsByKey[skillKey] ?? []
            let matchedCount = matched.count

            if matchedCount > expectedCount {
                // Excess skills will be removed by the caller
                continue
            } else if expectedCount > matchedCount {
                // Create missing skills
                let neededCount = expectedCount - matchedCount
                let components = skillKey.split(separator: "|")
                guard components.count == 2 else { continue }
                let skillName = String(components[0])
                let categoryName = String(components[1])
                let category = categoryMap[categoryName]

                for _ in 0..<neededCount {
                    // Distribute skills across sections using round-robin
                    let sectionIndex = sectionIndexCounter % max(sections.count, 1)
                    skillsToCreate.append(
                        (name: skillName, category: category, sectionIndex: sectionIndex))
                    sectionIndexCounter += 1
                }
            }
        }

        return skillsToCreate
    }

    private func createSkills(
        skillsToCreate: [(name: String, category: Category?, sectionIndex: Int)],
        routine: Routine,
        teamLevel: Int,
        sections: [RoutineScriptSection],
        sectionMap: [String: Section],
        context: NSManagedObjectContext
    ) {
        for skillInfo in skillsToCreate {
            let sectionIndex = min(skillInfo.sectionIndex, sections.count - 1)
            let targetSection = sections.isEmpty ? nil : sections[max(0, sectionIndex)]

            createSkill(
                name: skillInfo.name,
                definitionId: UUID(),
                routine: routine,
                teamLevel: teamLevel,
                category: skillInfo.category,
                section: targetSection,
                sectionMap: sectionMap,
                context: context
            )
        }
    }

    private func removeExcessSkills(
        matchedSkillsByKey: [String: [Skill]],
        expectedSkillCounts: [String: Int],
        in context: NSManagedObjectContext
    ) {
        for (skillKey, expectedCount) in expectedSkillCounts {
            let matched = matchedSkillsByKey[skillKey] ?? []
            let matchedCount = matched.count

            if matchedCount > expectedCount {
                let excessCount = matchedCount - expectedCount
                for i in 0..<excessCount {
                    context.delete(matched[i])
                }
            }
        }
    }

    private func createSkill(
        name: String,
        definitionId: UUID?,
        routine: Routine,
        teamLevel: Int,
        category: Category?,
        section: RoutineScriptSection?,
        sectionMap: [String: Section],
        context: NSManagedObjectContext
    ) {
        guard !name.isEmpty else { return }

        let skill = Skill(context: context)
        skill.id = UUID()
        skill.definitionId = definitionId
        skill.name = name
        skill.difficulty = "Level \(teamLevel)"
        skill.routine = routine
        skill.isSequence = false
        skill.isSpecialized = false

        // Use the provided section or default to "Section 1"
        let sectionName = section?.title ?? "Section 1"
        skill.sectionName = sectionName

        // Link to section if it exists in the map
        if let sectionEntity = sectionMap[sectionName] {
            skill.section = sectionEntity
            skill.sectionOrder = sectionEntity.order
        } else {
            // Fallback: use section order based on position in sections array
            // This should rarely happen if sections are synced before skills
            skill.sectionOrder = 1
        }

        // Set category if provided
        if let category = category {
            skill.category = category
        }
    }

    private func syncSectionsToRoutine(
        routine: Routine, sections: [RoutineScriptSection], context: NSManagedObjectContext
    ) -> [String: Section] {
        // Fetch existing sections in this context
        var sectionMap: [String: Section] = [:]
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

            let section =
                sectionMap[sectionName]
                ?? {
                    let newSection = Section(context: context)
                    newSection.id = UUID()
                    newSection.name = sectionName
                    newSection.routine = routine
                    newSection.order = sectionOrder
                    sectionMap[sectionName] = newSection
                    return newSection
                }()
            section.order = sectionOrder
        }

        // Update existing skills to reference their sections
        if let skills = routine.skills as? Set<Skill> {
            for skill in skills {
                guard
                    let skillInContext = try? context.existingObject(with: skill.objectID) as? Skill
                else { continue }

                if let sectionName = skillInContext.sectionName?.trimmingCharacters(
                    in: .whitespacesAndNewlines),
                    !sectionName.isEmpty,
                    let section = sectionMap[sectionName]
                {
                    skillInContext.sectionOrder = section.order
                    skillInContext.section = section
                }
            }
        }

        return sectionMap
    }

    // MARK: - Sync from Core Data

    private func setupCoreDataObservers() {
        Task { [weak self] in
            guard let self = self else { return }
            await self.observeAndProcessCoreDataChanges()
        }
    }

    /// Observes and processes merged Core Data notifications.
    private func observeAndProcessCoreDataChanges() async {
        guard !TestConfig.kIsRunningTests else { return }

        let saveNotifications = NotificationCenter.default.notifications(
            named: .NSManagedObjectContextDidSave)
        let assignmentNotifications = NotificationCenter.default.notifications(
            named: .skillAssignmentChanged)

        for await notification in merge(saveNotifications, assignmentNotifications) {
            handleCoreDataNotification(notification)
        }
    }

    /// Filters a notification and, if valid, triggers a debounced sync.
    private func handleCoreDataNotification(_ notification: Notification) {
        // 1. Filter out irrelevant notifications.
        guard shouldProcessNotification(notification) else { return }

        // 2. Trigger a debounced sync operation.
        debounceSyncFromCoreData()
    }

    /// Determines if a notification should trigger a sync operation.
    private func shouldProcessNotification(_ notification: Notification) -> Bool {
        // Don't sync if we are currently writing to Core Data.
        guard !isSyncingToCoreData else { return false }

        // For save notifications, ensure they come from our persistent store.
        if notification.name == .NSManagedObjectContextDidSave {
            guard let context = notification.object as? NSManagedObjectContext,
                context.persistentStoreCoordinator
                    == coreDataService.context.persistentStoreCoordinator
            else {
                return false
            }
        }

        return true
    }

    /// Schedules a `syncFromCoreData` call after a short delay, cancelling any previously scheduled sync.
    private func debounceSyncFromCoreData() {
        debounceTask?.cancel()

        debounceTask = Task { [weak self] in
            do {
                try await Task.sleep(nanoseconds: Self.syncDebounceInterval)
            } catch {
                return  // Task was cancelled, which is expected.
            }

            // Double-check after the delay that we are still clear to sync.
            guard let self = self, !self.isSyncingToCoreData else { return }

            await self.syncFromCoreData()
        }
    }

    /// Merge two async sequences into one AsyncStream
    private func merge(
        _ sequence1: NotificationCenter.Notifications,
        _ sequence2: NotificationCenter.Notifications
    ) -> AsyncStream<Notification> {
        AsyncStream { continuation in
            let task1 = Task {
                for await notification in sequence1 {
                    continuation.yield(notification)
                }
            }

            let task2 = Task {
                for await notification in sequence2 {
                    continuation.yield(notification)
                }
            }

            continuation.onTermination = { @Sendable _ in
                task1.cancel()
                task2.cancel()
            }
        }
    }

    func syncFromCoreData() async {
        guard !isSyncing else { return }
        isSyncing = true

        do {
            let skillData = try await fetchSkillData()
            let (updatedSections, updatedCategories) = processSkillData(skillData)
            continuation?.yield((updatedSections, updatedCategories))
        } catch {
            CoreDataErrorLogger.log(error, context: "Sync from Core Data")
        }
        isSyncing = false
    }

    private func fetchSkillData() async throws -> [Skill] {
        // Use the injected main context instead of guessing at runtime
        let service = BaseCoreDataService(context: mainContext)

        // Fetch skill object IDs in a background context to avoid crossing contexts with managed objects
        // swiftlint:disable:next nsmanagedobjectid
        let skillObjectIDs: [NSManagedObjectID] = try await service.performInBackground {
            // swiftlint:disable:next nsmanagedobjectid
            [weak self] (backgroundContext: NSManagedObjectContext) -> [NSManagedObjectID] in
            guard let self = self,
                let teamInContext = try? backgroundContext.existingObject(with: self.team.objectID)
                    as? Team,
                let routine = teamInContext.routine
            else { return [] }

            let request = NSFetchRequest<Skill>(entityName: EntityName.skill)
            request.predicate = NSPredicate(format: "routine == %@", routine)
            request.returnsObjectsAsFaults = false

            let fetched = try backgroundContext.fetch(request)
            return fetched.map { $0.objectID }
        }

        // Transfer to main context using object IDs
        // Note: This method is already @MainActor isolated, so we can use mainContext directly
        return skillObjectIDs.compactMap { try? mainContext.existingObject(with: $0) as? Skill }
    }

    private func processSkillData(_ skills: [Skill]) -> (
        [RoutineScriptSection], [RoutineDifficultyCategoryPlan]
    ) {
        let updatedSections = buildSectionsFromSkills(skills)
        let updatedCategories = buildCategoriesFromSkills(skills)
        return (updatedSections, updatedCategories)
    }

    // MARK: - Process Skill Data Helper Functions

    private func buildSectionsFromSkills(_ skills: [Skill]) -> [RoutineScriptSection] {
        let sectionsByOrder = Dictionary(grouping: skills, by: { $0.sectionOrder })
        return sectionsByOrder.keys.sorted().compactMap { order in
            guard let sectionSkills = sectionsByOrder[order] else { return nil }
            let sectionName = sectionSkills.first?.sectionName ?? "Section \(order)"
            var counts: [String: Int] = [:]
            for skill in sectionSkills {
                if let categoryName = skill.category?.name {
                    counts[categoryName, default: 0] += 1
                }
            }
            return RoutineScriptSection(title: sectionName, counts: counts)
        }
    }

    private func buildCategoriesFromSkills(_ skills: [Skill]) -> [RoutineDifficultyCategoryPlan] {
        // Group skills by their mapped category type
        let skillsByCategory = Dictionary(
            grouping: skills,
            by: { skill -> RoutineDifficultyCategoryType? in
                skill.derivedCategoryType
            })

        return UnitedDifficultyTemplate.defaultCategories().map { categoryPlan in
            var mutablePlan = categoryPlan
            let categorySkills = skillsByCategory[categoryPlan.type] ?? []

            if Self.skillGroupCategoryTypes.contains(categoryPlan.type) {
                mutablePlan.skillGroups = buildSkillGroups(
                    from: categorySkills,
                    categoryType: categoryPlan.type,
                    minEntries: getMinEntries(for: categoryPlan.type)
                )

                // Auto-populate participation driver if applicable
                if mutablePlan.participationDriver != nil {
                    // Find skill with max participation
                    if let maxSkill = mutablePlan.skillGroups.max(by: {
                        $0.participantCount < $1.participantCount
                    }),
                        maxSkill.participantCount > 0
                    {

                        let athleteCount = self.team.athletes?.count ?? 0
                        if let rubricRow = UnitedBuildingRubric.row(forAthleteCount: athleteCount) {
                            let maxRequired = rubricRow.maxGroups
                            if maxSkill.participantCount >= maxRequired {
                                mutablePlan.participationDriver?.skillName = maxSkill.skillName
                            }
                        }
                    }
                }
            }
            return mutablePlan
        }
    }

    private func mapSkillToCategoryType(_ skill: Skill) -> RoutineDifficultyCategoryType? {
        let categoryName = skill.category?.name ?? ""
        let skillName = skill.name ?? ""
        let sectionName = skill.sectionName ?? ""

        // Jumps often appear under Standing Tumbling but should be categorized as Jumps
        if skillName.localizedCaseInsensitiveContains("Jump") {
            return .jumps
        }

        if categoryName.contains("Stunts") { return .stunts }

        // Match Engine Logic: Pyramids identified by section name
        if sectionName.localizedCaseInsensitiveContains("Pyramid") { return .pyramid }
        if categoryName.contains("Pyramid") { return .pyramid }

        if categoryName.contains("Tosses") { return .tosses }
        if categoryName.contains("Standing Tumbling") { return .standingTumbling }
        if categoryName.contains("Running Tumbling") { return .runningTumbling }

        // Fallback for exact matches if simple contains didn't catch it (though unlikely)
        return RoutineDifficultyCategoryType.allCases.first { type in
            categoryName == type.displayName
        }
    }

    private func buildSkillGroups(
        from skills: [Skill], categoryType: RoutineDifficultyCategoryType, minEntries: Int
    ) -> [SkillGroupEntry] {
        // Prefer grouping by definitionId if available, fall back to name for legacy data
        let groupedSkills = Dictionary(grouping: skills, by: { skill in
            // If we have a definition ID, use its UUID string as key, otherwise use name
            if let defId = skill.definitionId {
                return defId.uuidString
            }
            return skill.name ?? ""
        })
        
        let skillGroups = groupedSkills.mapValues {
            skills -> (groupCount: Int, unassignedCount: Int, name: String, definitionId: UUID?) in
            let assignedCount = skills.reduce(0) { total, skill in
                total + skill.participationCount(for: categoryType)
            }
            let unassignedCount = skills.filter { skill in
                skill.participationCount(for: categoryType) == 0
            }.count
            
            // Use name/id from first skill in group
            let representative = skills.first
            let name = representative?.name ?? ""
            let defId = representative?.definitionId
            
            return (assignedCount, unassignedCount, name, defId)
        }

        var groupEntries =
            skillGroups
            .filter { key, _ in !key.isEmpty }
            .map { key, value in
                SkillGroupEntry(
                    id: UUID(), // View Model Entry ID (ephemeral or persistent?) - Use UUID() for now as it reconstructs
                    definitionId: value.definitionId,
                    skillName: value.name,
                    participantCount: value.groupCount,
                    unassignedCount: value.unassignedCount
                )
            }
            .sorted { $0.skillName < $1.skillName }

        while groupEntries.count < minEntries {
            groupEntries.append(
                SkillGroupEntry(skillName: "", participantCount: 0, unassignedCount: 0))
        }

        return groupEntries
    }

    private func getMinEntries(for categoryType: RoutineDifficultyCategoryType) -> Int {
        return ScoringParticipationRules.minEntries(for: categoryType)
    }
}
