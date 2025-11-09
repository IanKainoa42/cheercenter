import CoreData
import Combine
import Foundation

/// A service that synchronizes the `RoutineScriptViewModel` state with Core Data entities (`Routine`, `Skill`, `Section`).
@MainActor
final class RoutineScriptSyncService {
    /// Publishes updates when Core Data changes require the script to be reloaded.
    let scriptDidUpdate = PassthroughSubject<([RoutineScriptSection], [RoutineDifficultyCategoryPlan]), Never>()

    private let team: Team
    private let coreDataService: BaseCoreDataService
    private var coreDataObserver: NSObjectProtocol?
    private var skillAssignmentObserver: NSObjectProtocol?
    private var isSyncing = false
    private var isSyncingToCoreData = false

    private static let skillGroupCategoryTypes: Set<RoutineDifficultyCategoryType> = [
        .stunts, .tosses, .pyramid, .standingTumbling, .runningTumbling, .jumps
    ]

    init(team: Team, coreDataService: BaseCoreDataService) {
        self.team = team
        self.coreDataService = coreDataService
        setupCoreDataObservers()
    }

    deinit {
        if let observer = coreDataObserver { NotificationCenter.default.removeObserver(observer) }
        if let observer = skillAssignmentObserver { NotificationCenter.default.removeObserver(observer) }
    }

    // MARK: - Sync to Core Data

    func syncToCoreData(sections: [RoutineScriptSection], categories: [RoutineDifficultyCategoryPlan]) {
        guard !isSyncing else { return }
        isSyncing = true
        isSyncingToCoreData = true

        Task {
            do {
                try await coreDataService.performInBackgroundAndSave { [weak self] (backgroundContext: NSManagedObjectContext) -> Void in
                    guard let self = self else { return }
                    guard let teamInContext = try? backgroundContext.existingObject(with: self.team.objectID) as? Team else {
                        print("RoutineScriptSyncService: Failed to fetch team in background context")
                        return
                    }

                    let routine = self.ensureRoutineExists(for: teamInContext, in: backgroundContext)
                    // Sync sections first to ensure they exist before creating skills
                    let sectionMap = self.syncSectionsToRoutine(routine: routine, sections: sections, context: backgroundContext)
                    // Then sync skills, which will reference the sections
                    self.syncDifficultyCategoriesToSkills(routine: routine, team: teamInContext, categories: categories, sections: sections, sectionMap: sectionMap, context: backgroundContext)
                }
            } catch {
                let nsError = error as NSError
                print("Failed to sync routine script to Core Data: \(error.localizedDescription)")
                if let detailedErrors = nsError.userInfo[NSDetailedErrorsKey] as? [NSError] {
                    for detailedError in detailedErrors {
                        print("  - \(detailedError.localizedDescription)")
                        if let object = detailedError.userInfo[NSValidationObjectErrorKey] {
                            print("    Object: \(object)")
                        }
                        if let key = detailedError.userInfo[NSValidationKeyErrorKey] as? String {
                            print("    Key: \(key)")
                        }
                        if let value = detailedError.userInfo[NSValidationValueErrorKey] {
                            print("    Value: \(value)")
                        }
                    }
                } else {
                    if let object = nsError.userInfo[NSValidationObjectErrorKey] {
                        print("  Object: \(object)")
                    }
                    if let key = nsError.userInfo[NSValidationKeyErrorKey] as? String {
                        print("  Key: \(key)")
                    }
                    if let value = nsError.userInfo[NSValidationValueErrorKey] {
                        print("  Value: \(value)")
                    }
                }
            }
            // Add a small delay before allowing reverse sync to prevent race conditions
            try? await Task.sleep(nanoseconds: 100_000_000) // 100ms delay
            await MainActor.run {
                self.isSyncingToCoreData = false
                self.isSyncing = false
            }
        }
    }

    private func ensureRoutineExists(for team: Team, in context: NSManagedObjectContext) -> Routine {
        if let existingRoutine = team.routine {
            return existingRoutine
        } else {
            let newRoutine = Routine(context: context)
            newRoutine.id = UUID()
            newRoutine.createdDate = Date()
            newRoutine.team = team
            return newRoutine
        }
    }

    private func syncDifficultyCategoriesToSkills(routine: Routine, team: Team, categories: [RoutineDifficultyCategoryPlan], sections: [RoutineScriptSection], sectionMap: [String: Section], context: NSManagedObjectContext) {
        // Fetch existing skills in this context
        let existingSkills = (routine.skills as? Set<Skill> ?? []).compactMap { skill -> Skill? in
            try? context.existingObject(with: skill.objectID) as? Skill
        }
        
        // Build expected skill counts by key (name|category)
        var expectedSkillCounts: [String: Int] = [:]
        var skillsToCreate: [(name: String, categoryName: String, category: NSManagedObject?)] = []
        
        for categoryPlan in categories {
            let categoryName = categoryPlan.type.displayName
            _ = try? fetchCategory(named: categoryName, in: context)

            // Handle skill groups (stunts, tosses, pyramid, etc.)
            for skillGroup in categoryPlan.skillGroups where !skillGroup.skillName.isEmpty && skillGroup.groupCount > 0 {
                let skillKey = "\(skillGroup.skillName)|\(categoryName)"
                expectedSkillCounts[skillKey, default: 0] += skillGroup.groupCount
            }

            // Handle skill slots
            for slot in categoryPlan.skillSlots where !slot.skillName.isEmpty {
                let skillKey = "\(slot.skillName)|\(categoryName)"
                expectedSkillCounts[skillKey, default: 0] += 1
            }
        }
        
        // Group existing skills by key
        var existingSkillsByKey: [String: [Skill]] = [:]
        for skill in existingSkills {
            let skillKey = "\(skill.name ?? "")|\(skill.category?.name ?? "")"
            existingSkillsByKey[skillKey, default: []].append(skill)
        }
        
        // Remove excess skills and create missing ones
        for (skillKey, expectedCount) in expectedSkillCounts {
            let existing = existingSkillsByKey[skillKey] ?? []
            let existingCount = existing.count
            
            if existingCount > expectedCount {
                // Remove excess skills
                let excessCount = existingCount - expectedCount
                for i in 0..<excessCount {
                    context.delete(existing[i])
                }
            } else if expectedCount > existingCount {
                // Create missing skills
                let neededCount = expectedCount - existingCount
                let components = skillKey.split(separator: "|")
                guard components.count == 2 else { continue }
                let skillName = String(components[0])
                let categoryName = String(components[1])
                let category = try? fetchCategory(named: categoryName, in: context)
                
                for _ in 0..<neededCount {
                    skillsToCreate.append((name: skillName, categoryName: categoryName, category: category))
                }
            }
        }
        
        // Remove skills that aren't in the expected set at all
        for (skillKey, skills) in existingSkillsByKey {
            if expectedSkillCounts[skillKey] == nil {
                for skill in skills {
                    context.delete(skill)
                }
            }
        }
        
        // Create new skills
        for skillInfo in skillsToCreate {
            createSkill(
                name: skillInfo.name,
                routine: routine,
                team: team,
                category: skillInfo.category,
                sections: sections,
                sectionMap: sectionMap,
                context: context
            )
        }
    }

    private func createSkill(
        name: String,
        routine: Routine,
        team: Team,
        category: NSManagedObject?,
        sections: [RoutineScriptSection],
        sectionMap: [String: Section],
        context: NSManagedObjectContext
    ) {
        guard !name.isEmpty else { return }
        
        let skill = Skill(context: context)
        skill.id = UUID()
        skill.name = name
        skill.difficulty = "Level \(team.level)"
        skill.routine = routine
        skill.isSequence = false
        skill.isSpecialized = false
        
        // Use the first section or default to "Section 1"
        let sectionName = sections.first?.title ?? "Section 1"
        skill.sectionName = sectionName
        skill.sectionOrder = Int16(sections.firstIndex(where: { $0.title == sectionName }) ?? 0) + 1
        
        // Link to section if it exists
        if let section = sectionMap[sectionName] {
            skill.section = section
            skill.sectionOrder = section.order
        }
        
        // Set category if provided
        if let category = category {
            skill.setValue(category, forKey: "category")
        }
    }

    private func syncSectionsToRoutine(routine: Routine, sections: [RoutineScriptSection], context: NSManagedObjectContext) -> [String: Section] {
        // Fetch existing sections in this context
        var sectionMap: [String: Section] = [:]
        if let existingSections = routine.sections as? Set<Section> {
            for section in existingSections {
                if let name = section.name,
                   let sectionInContext = try? context.existingObject(with: section.objectID) as? Section {
                    sectionMap[name] = sectionInContext
                }
            }
        }

        // Create or update sections
        for (index, scriptSection) in sections.enumerated() {
            let sectionOrder = Int16(index + 1)
            let sectionName = scriptSection.title.trimmingCharacters(in: .whitespacesAndNewlines)
            
            guard !sectionName.isEmpty else { continue }
            
            let section = sectionMap[sectionName] ?? {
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
                guard let skillInContext = try? context.existingObject(with: skill.objectID) as? Skill else { continue }
                
                if let sectionName = skillInContext.sectionName?.trimmingCharacters(in: .whitespacesAndNewlines),
                   !sectionName.isEmpty,
                   let section = sectionMap[sectionName] {
                    skillInContext.sectionOrder = section.order
                    skillInContext.section = section
                }
            }
        }
        
        return sectionMap
    }

    private func fetchCategory(named name: String, in context: NSManagedObjectContext) throws -> NSManagedObject? {
        let request = NSFetchRequest<NSManagedObject>(entityName: "Category")
        request.predicate = NSPredicate(format: "name == %@", name)
        return try context.fetch(request).first
    }

    // MARK: - Sync from Core Data

    private func setupCoreDataObservers() {
        guard !TestConfig.kIsRunningTests else { return }

        // Capture coordinator before closure to avoid MainActor isolation issues
        let coordinator = coreDataService.context.persistentStoreCoordinator

        let handler: (Notification) async -> Void = { [weak self] _ in
            guard let self = self else { return }
            // Don't sync back if we're currently syncing TO Core Data (prevents overwriting user changes)
            guard !self.isSyncingToCoreData else { return }
            try? await Task.sleep(nanoseconds: 500_000_000) // 500ms debounce
            // Double-check after debounce that we're still not syncing to Core Data
            guard !self.isSyncingToCoreData else { return }
            await self.syncFromCoreData()
        }

        coreDataObserver = NotificationCenter.default.addObserver(forName: .NSManagedObjectContextDidSave, object: nil, queue: .main) { notification in
            guard let context = notification.object as? NSManagedObjectContext,
                  context.persistentStoreCoordinator == coordinator else { return }
            Task { await handler(notification) }
        }

        skillAssignmentObserver = NotificationCenter.default.addObserver(forName: .skillAssignmentChanged, object: nil, queue: .main) { notification in
            Task { await handler(notification) }
        }
    }

    private func syncFromCoreData() async {
        guard !isSyncing else { return }
        isSyncing = true

        do {
            let skillData = try await fetchSkillData()
            let (updatedSections, updatedCategories) = processSkillData(skillData)
            scriptDidUpdate.send((updatedSections, updatedCategories))
        } catch {
            print("Failed to sync from Core Data to script: \(error.localizedDescription)")
        }
        isSyncing = false
    }

    private func fetchSkillData() async throws -> [Skill] {
        // Determine the main context from the team's context or fall back to the app's persistence controller
        let mainContext: NSManagedObjectContext
        if let teamContext = team.managedObjectContext {
            mainContext = teamContext
        } else if TestConfig.kIsRunningTests {
            mainContext = PersistenceController.preview.container.viewContext
        } else {
            mainContext = PersistenceController.shared.container.viewContext
        }

        // Create a local service bound to the correct coordinator/context so background work is safe
        let service = BaseCoreDataService(context: mainContext)

        // Fetch skill object IDs in a background context to avoid crossing contexts with managed objects
        let skillObjectIDs: [NSManagedObjectID] = try await service.performInBackground { [weak self] (backgroundContext: NSManagedObjectContext) -> [NSManagedObjectID] in
            guard let self = self,
                  let teamInContext = try? backgroundContext.existingObject(with: self.team.objectID) as? Team,
                  let routine = teamInContext.routine else { return [] }

            let request = NSFetchRequest<Skill>(entityName: "Skill")
            request.predicate = NSPredicate(format: "routine == %@", routine)
            request.returnsObjectsAsFaults = false

            let fetched = try backgroundContext.fetch(request)
            return fetched.map { $0.objectID }
        }

        // Transfer to main context using object IDs
        // Note: This method is already @MainActor isolated, so we can use mainContext directly
        return skillObjectIDs.compactMap { try? mainContext.existingObject(with: $0) as? Skill }
    }

    private func processSkillData(_ skills: [Skill]) -> ([RoutineScriptSection], [RoutineDifficultyCategoryPlan]) {
        // Update Sections
        let sectionsByOrder = Dictionary(grouping: skills, by: { $0.sectionOrder })
        let updatedSections: [RoutineScriptSection] = sectionsByOrder.keys.sorted().compactMap { order in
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

        // Update Difficulty Categories
        let skillsByCategory = Dictionary(grouping: skills, by: { $0.category?.name ?? "Unknown" })
        let updatedCategories: [RoutineDifficultyCategoryPlan] = UnitedDifficultyTemplate.defaultCategories().map { categoryPlan in
            var mutablePlan = categoryPlan
            let categorySkills = skillsByCategory[categoryPlan.type.displayName] ?? []

            if Self.skillGroupCategoryTypes.contains(categoryPlan.type) {
                let skillGroups = Dictionary(grouping: categorySkills, by: { $0.name ?? "" })
                    .mapValues { $0.count }
                    .filter { !$0.key.isEmpty }

                var groupEntries = skillGroups.map { SkillGroupEntry(skillName: $0.key, groupCount: $0.value) }
                    .sorted { $0.skillName < $1.skillName }

                let minEntries: Int
                switch categoryPlan.type {
                case .stunts, .pyramid: minEntries = 4
                case .tosses, .standingTumbling, .runningTumbling, .jumps: minEntries = 2
                }
                while groupEntries.count < minEntries {
                    groupEntries.append(SkillGroupEntry(skillName: "", groupCount: 0))
                }
                mutablePlan.skillGroups = groupEntries
            }
            return mutablePlan
        }

        return (updatedSections, updatedCategories)
    }
}
