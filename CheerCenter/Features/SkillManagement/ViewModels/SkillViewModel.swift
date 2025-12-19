//
//  SkillViewModel.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation
import SwiftUI

extension Notification.Name {
    static let skillAssignmentChanged = Notification.Name("skillAssignmentChanged")
}

@MainActor
public final class SkillViewModel: ObservableObject, BaseViewModel, SkillViewModelProtocol {
    @Published public var viewState = ViewState()
    internal let coreDataService: BaseCoreDataService
    private let skillStuntAssignmentService: SkillStuntAssignmentService

    // MARK: - Initialization

    init(coreDataService: BaseCoreDataService? = nil) {
        self.coreDataService = coreDataService ?? BaseCoreDataService()
        self.skillStuntAssignmentService = SkillStuntAssignmentService(
            context: self.coreDataService.context)
        NotificationCenter.default.addObserver(
            self, selector: #selector(officialSkillsDidUpdate),
            name: OfficialSkillsData.skillsDidUpdateNotification, object: nil)
        initializeCacheIfNeeded()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - Computed Properties

    var context: NSManagedObjectContext {
        coreDataService.context
    }

    private var viewContext: NSManagedObjectContext {
        coreDataService.context
    }

    // MARK: - Skill-Specific Methods

    func createEntity<T: NSManagedObject>(
        entityName: String,
        context: NSManagedObjectContext,
        configure: (T) -> Void
    ) throws -> T {
        guard let entity = NSEntityDescription.entity(forEntityName: entityName, in: context) else {
            AppLogger.info(
                "SkillViewModel: Failed to create \(entityName) entity", category: .business)
            throw NSError(
                domain: "SkillViewModel", code: 1_001,
                userInfo: [NSLocalizedDescriptionKey: "Failed to create \(entityName) entity"])
        }

        let object = T(entity: entity, insertInto: context)
        configure(object)
        return object
    }

    // CategoryService integration for skill categorization
    private func getCategory(by name: String) -> NSManagedObject? {
        CategoryService.shared.getCategory(by: name)
    }

    func getAllCategories() -> [NSManagedObject] {
        CategoryService.shared.getAllCategories()
    }
    // MARK: - Constants

    static let difficultyLevels = [
        "Level Appropriate", "Advanced Level Appropriate", "Elite Level Appropriate",
    ]

    // Cache for skill type checks to avoid expensive lookups
    private var stuntSkillCache: Set<String> = []
    private var tossSkillCache: Set<String> = []
    private var cacheInitialized = false
    private var cacheInitializing = false
    private var cacheError: String?

    // MARK: - Skill Management

    func addSkill(
        to section: Section,
        name: String,
        difficulty: String,
        context: NSManagedObjectContext,
        categoryName: String? = nil
    ) {
        addSkillInternal(
            to: section,
            name: name,
            difficulty: difficulty,
            context: context,
            categoryName: categoryName,
            isSequence: false,
            sequenceSkills: nil
        )
    }

    func addSkillSequence(
        to section: Section,
        name: String,
        difficulty: String,
        sequenceSkills: String,
        context: NSManagedObjectContext,
        categoryName: String? = nil
    ) {
        // Basic validation
        if let validationError = ValidationUtils.validateNotEmpty(
            sequenceSkills, fieldName: "Sequence skills")
        {
            viewState.setError(validationError)
            return
        }

        addSkillInternal(
            to: section,
            name: name,
            difficulty: difficulty,
            context: context,
            categoryName: categoryName,
            isSequence: true,
            sequenceSkills: sequenceSkills
        )
    }

    func deleteSkill(_ skill: Skill, context: NSManagedObjectContext) {
        Task {
            await withLoading(operation: {
                try await self.coreDataService.performInBackgroundAndSave { _ in
                    // Get the object in the current context before deleting
                    let skillInContext = context.object(with: skill.objectID)
                    context.delete(skillInContext)
                    return true
                }
            })
        }
    }

    // MARK: - Private Helpers

    private func addSkillInternal(
        to section: Section,
        name: String,
        difficulty: String,
        context: NSManagedObjectContext,
        categoryName: String?,
        isSequence: Bool,
        sequenceSkills: String?
    ) {
        // Basic validation
        if let validationError = ValidationUtils.validateNotEmpty(name, fieldName: "Skill name") {
            viewState.setError(validationError)
            return
        }

        Task {
            await withLoading(operation: {
                try await self.coreDataService.performInBackgroundAndSave { context in
                    // Use the section directly

                    // Create Skill using the new subclass
                    let skill = Skill(context: context)
                    skill.id = UUID()
                    skill.name = name
                    skill.difficulty = difficulty
                    skill.isSequence = isSequence
                    skill.isSpecialized = false
                    skill.sequenceSkills = sequenceSkills

                    // We need to fetch the section in the background context
                    if let sectionInContext = context.object(with: section.objectID) as? Section {
                        skill.section = sectionInContext
                        sectionInContext.addToSkills(skill)
                    }

                    // Assign category if provided
                    if let categoryName = categoryName,
                        let category = self.getCategory(by: categoryName) as? Category,
                        let categoryInContext = context.object(with: category.objectID) as? Category
                    {
                        skill.category = categoryInContext
                    }

                    return skill
                }
            })
        }
    }

    // MARK: - Athlete Assignment

    func assignAthlete(
        _ athlete: Athlete, to skill: Skill, context: NSManagedObjectContext
    ) {
        // Validate that this is not a stunt/toss skill before allowing individual athlete assignment
        if isStuntOrTossSkill(skill) {
            AppLogger.info(
                "SkillViewModel: Cannot assign individual athlete to stunt/toss skill: \(skill.name ?? "Unknown")",
                category: .business)
            return
        }

        Task {
            await withLoading(
                operation: {
                    try await self.coreDataService.performInBackgroundAndSave { _ in
                        guard let skillInContext = context.object(with: skill.objectID) as? Skill,
                            let athleteInContext = context.object(with: athlete.objectID)
                                as? Athlete
                        else {
                            return false
                        }

                        // Use Core Data generated methods for relationship management
                        skillInContext.addToAthletes(athleteInContext)

                        return true
                    }
                },
                onSuccess: { (_: Bool) in
                    self.notifyAssignmentChange()
                })
        }
    }

    // MARK: - Classification Helpers

    @objc private func officialSkillsDidUpdate() {
        // Reset cache and re-initialize
        cacheInitialized = false
        cacheInitializing = false
        stuntSkillCache.removeAll()
        tossSkillCache.removeAll()
        initializeCacheIfNeeded()
    }

    private func initializeCacheIfNeeded() {
        Task {
            // Check if data is ready asynchronously
            guard !cacheInitialized, !cacheInitializing, await OfficialSkillsData.shared.isDataReady
            else {
                return
            }

            cacheInitializing = true
            cacheError = nil

            // Use async method to get skills
            do {
                let allSkills = try await OfficialSkillsData.shared.getAllSkills()

                // Process on background thread, then update on main actor
                let stuntSkills = Set(
                    allSkills.filter { OfficialSkillsData.shared.isStuntSkillName($0.name) }.map {
                        $0.name
                    })
                let tossSkills = Set(
                    allSkills.filter { OfficialSkillsData.shared.isTossSkillName($0.name) }.map {
                        $0.name
                    })

                await MainActor.run {
                    self.stuntSkillCache = stuntSkills
                    self.tossSkillCache = tossSkills
                    self.cacheInitialized = true
                    self.cacheInitializing = false
                }
            } catch {
                await MainActor.run {
                    self.cacheError = error.localizedDescription
                    self.cacheInitializing = false
                }
            }
        }
    }

    func isStuntSkill(_ skillName: String) -> Bool {
        // initializeCacheIfNeeded() is called by the initializer and notification
        // If cache is not ready yet or has error, return false (safe default)
        guard cacheInitialized && cacheError == nil else { return false }
        return stuntSkillCache.contains(skillName)
    }

    func isTossSkill(_ skillName: String) -> Bool {
        // initializeCacheIfNeeded() is called by the initializer and notification
        // If cache is not ready yet or has error, return false (safe default)
        guard cacheInitialized && cacheError == nil else { return false }
        return tossSkillCache.contains(skillName)
    }

    // MARK: - Skill Classification by Core Data Category

    /// Check if a skill is a stunt skill based on its Core Data category
    func isStuntSkillByCategory(_ skill: Skill) -> Bool {
        guard let category = skill.category,
            let categoryName = category.value(forKey: "name") as? String
        else {
            return false
        }
        return categoryName == "Stunt" || categoryName == "Stunts"
    }

    /// Check if a skill is a toss skill based on its Core Data category
    func isTossSkillByCategory(_ skill: Skill) -> Bool {
        guard let category = skill.category,
            let categoryName = category.value(forKey: "name") as? String
        else {
            return false
        }
        return categoryName == "Toss" || categoryName == "Tosses"
    }

    /// Check if a skill is a stunt/toss skill using both cache and Core Data metadata plus heuristics
    func isStuntOrTossSkill(_ skill: Skill) -> Bool {
        // First try the cache-based method
        if let skillName = skill.name {
            if isStuntSkill(skillName) || isTossSkill(skillName) {
                return true
            }
        }

        // Check Core Data category
        if let category = skill.category,
            let categoryName = category.value(forKey: "name") as? String
        {
            if SkillCategoryConstants.isStuntCategory(categoryName)
                || SkillCategoryConstants.isTossCategory(categoryName)
            {
                return true
            }
        }

        // Use section name heuristics
        let section = skill.sectionName?.lowercased() ?? ""
        if section.contains("stunt") || section.contains("pyramid") || section.contains("toss") {
            return true
        }

        // Use name heuristics for manually entered skills
        let name = (skill.name ?? "").lowercased()
        if name.contains("stunt") || name.contains("pyramid") || name.contains("liberty")
            || name.contains("cupie") || name.contains("basket") || name.contains("toss")
            || name.contains("rewind") || name.contains("ball up")
        {
            return true
        }

        return false
    }

    func unassignAthlete(
        _ athlete: Athlete, from skill: Skill, context: NSManagedObjectContext
    ) {
        Task {
            await withLoading(
                operation: {
                    try await self.coreDataService.performInBackgroundAndSave { _ in
                        guard let skillInContext = context.object(with: skill.objectID) as? Skill,
                            let athleteInContext = context.object(with: athlete.objectID)
                                as? Athlete
                        else {
                            return false
                        }

                        // Use Core Data generated methods for relationship management
                        skillInContext.removeFromAthletes(athleteInContext)

                        return true
                    }
                },
                onSuccess: { (_: Bool) in
                    self.notifyAssignmentChange()
                })
        }
    }

    func isAthleteAssigned(_ athlete: Athlete, to skill: Skill) -> Bool {
        guard let athletes = skill.athletes as? Set<Athlete> else { return false }
        return athletes.contains(athlete)
    }

    // MARK: - Stunt Group Assignment

    func assignStuntGroup(
        _ stuntGroup: StuntGroup, to skill: Skill, context: NSManagedObjectContext
    ) {
        Task {
            await withLoading(
                operation: {
                    try await self.coreDataService.performInBackgroundAndSave { _ in
                        guard let skillInContext = context.object(with: skill.objectID) as? Skill,
                            let stuntGroupInContext = context.object(with: stuntGroup.objectID)
                                as? StuntGroup
                        else {
                            return false
                        }

                        self.skillStuntAssignmentService.assignStuntGroup(
                            stuntGroupInContext, to: skillInContext)
                        return true
                    }
                },
                onSuccess: { (_: Bool) in
                    self.notifyAssignmentChange()
                })
        }
    }

    func unassignStuntGroup(
        _ stuntGroup: StuntGroup, from skill: Skill, context: NSManagedObjectContext
    ) {
        Task {
            await withLoading(
                operation: {
                    try await self.coreDataService.performInBackgroundAndSave { _ in
                        guard let skillInContext = context.object(with: skill.objectID) as? Skill,
                            let stuntGroupInContext = context.object(with: stuntGroup.objectID)
                                as? StuntGroup
                        else {
                            return false
                        }
                        self.skillStuntAssignmentService.unassignStuntGroup(
                            stuntGroupInContext, from: skillInContext)
                        return true
                    }
                },
                onSuccess: { (_: Bool) in
                    self.notifyAssignmentChange()
                })
        }
    }

    func isStuntGroupAssigned(_ stuntGroup: StuntGroup, to skill: Skill) -> Bool {
        guard let stuntGroups = skill.stuntGroups as? Set<StuntGroup> else { return false }
        return stuntGroups.contains(stuntGroup)
    }

    // MARK: - Official Skills

    // Official skills methods moved to SkillViewModel+Official.swift

    // MARK: - Skill Updates

    func updateSkill(
        _ skill: Skill,
        name: String,
        difficulty: String,
        context: NSManagedObjectContext,
        isNameCustomized: Bool = false
    ) {
        // Basic validation
        if let validationError = ValidationUtils.validateNotEmpty(name, fieldName: "Skill name") {
            viewState.setError(validationError)
            return
        }

        Task {
            await withLoading(operation: {
                try await self.coreDataService.performInBackgroundAndSave { context in
                    guard let skillInContext = context.object(with: skill.objectID) as? Skill else {
                        return false
                    }

                    // Use typed property access for better type safety
                    skillInContext.difficulty = difficulty

                    if isNameCustomized {
                        skillInContext.name = name
                    } else {
                        skillInContext.name = self.getDefaultNameForDifficulty(difficulty)
                    }

                    return true
                }
            })
        }
    }

    func replaceSkill(
        _ skill: Skill, with officialSkill: [String: Any], context: NSManagedObjectContext
    ) {
        Task {
            await withLoading(operation: {
                try await self.coreDataService.performInBackgroundAndSave { context in
                    guard let skillInContext = context.object(with: skill.objectID) as? Skill else {
                        return false
                    }

                    // Use typed property access for better type safety
                    skillInContext.name = officialSkill["name"] as? String
                    skillInContext.difficulty = officialSkill["difficulty"] as? String
                    skillInContext.isSequence = officialSkill["isSequence"] as? Bool ?? false
                    skillInContext.sequenceSkills = officialSkill["sequenceSkills"] as? String

                    if let categoryName = officialSkill["category"] as? String {
                        let request: NSFetchRequest<Category> = Category.fetchRequest()
                        request.predicate = NSPredicate(format: "name == %@", categoryName)
                        if let category = try? context.fetch(request).first {
                            skillInContext.category = category
                        }
                    }

                    return true
                }
            })
        }
    }

    // MARK: - Helper Methods

    func getSequenceSkillCounts(for skill: Skill) -> [String: Int] {
        guard skill.isSequence,
            let sequenceSkills = skill.sequenceSkills
        else { return [:] }
        return parseSequenceSkills(sequenceSkills)
    }

    /// Get the total number of skill instances (athletes assigned to skills)
    func getTotalSkillInstances(for skills: [Skill]) -> Int {
        skills.reduce(0) { total, skill in
            let athletes = skill.athletes
            return total + (athletes?.count ?? 0)
        }
    }

    /// Get the number of skill instances for a single skill
    func getSkillInstances(for skill: Skill) -> Int {
        let athletes = skill.athletes
        return athletes?.count ?? 0
    }

    private func parseSequenceSkills(_ sequenceSkills: String) -> [String: Int] {
        // Parse sequence skills string and return counts
        // This is a simplified implementation
        let skills = sequenceSkills.components(separatedBy: ",")
        var counts: [String: Int] = [:]

        for skill in skills {
            let trimmedSkill = skill.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmedSkill.isEmpty {
                counts[trimmedSkill, default: 0] += 1
            }
        }

        return counts
    }

    private func getDefaultNameForDifficulty(_ difficulty: String) -> String {
        switch difficulty {
        case "Level Appropriate":
            return "Basic Skill"
        case "Advanced Level Appropriate":
            return "Advanced Skill"
        case "Elite Level Appropriate":
            return "Elite Skill"
        default:
            return "Custom Skill"
        }
    }
    // MARK: - Official Skills Helpers
    // Helper accessors moved to SkillViewModel+Official.swift

    // MARK: - Category Management

    /// Get skills for a specific category
    func getSkillsForCategory(_ category: Category) -> [Skill] {
        let request: NSFetchRequest<Skill> = Skill.fetchRequest()
        request.predicate = NSPredicate(format: "category == %@", category)
        return (try? viewContext.fetch(request)) ?? []
    }

    /// Assign a category to a skill
    func assignCategoryToSkill(_ skill: Skill, category: Category) {
        Task {
            await withLoading(operation: {
                try await self.coreDataService.performInBackgroundAndSave { _ in
                    guard let skillInContext = self.context.object(with: skill.objectID) as? Skill,
                        let categoryInContext = self.context.object(with: category.objectID)
                            as? Category
                    else {
                        return ()
                    }
                    skillInContext.category = categoryInContext
                    return ()
                }
            })
        }
    }

    /// Get categories for a routine
    func getCategoriesForRoutine(_ routine: Routine) -> [Category] {
        guard let categories = routine.categories else { return [] }
        return categories.allObjects as? [Category] ?? []
    }

    /// Get categories for a section
    func getCategoriesForSection(_ section: Section) -> [Category] {
        guard let categories = section.categories else { return [] }
        return categories.allObjects as? [Category] ?? []
    }

    /// Add a category to a routine
    func addCategoryToRoutine(_ category: Category, routine: Routine) {
        Task {
            await withLoading(operation: {
                try await self.coreDataService.performInBackgroundAndSave { _ in
                    guard
                        let routineInContext = self.context.object(with: routine.objectID)
                            as? Routine,
                        let categoryInContext = self.context.object(with: category.objectID)
                            as? Category
                    else {
                        return ()
                    }
                    routineInContext.addToCategories(categoryInContext)
                    return ()
                }
            })
        }
    }

    /// Add a category to a section
    func addCategoryToSection(_ category: Category, section: Section) {
        Task {
            await withLoading(operation: {
                try await self.coreDataService.performInBackgroundAndSave { _ in
                    guard
                        let sectionInContext = self.context.object(with: section.objectID)
                            as? Section,
                        let categoryInContext = self.context.object(with: category.objectID)
                            as? Category
                    else {
                        return ()
                    }
                    sectionInContext.addToCategories(categoryInContext)
                    return ()
                }
            })
        }
    }

    // MARK: - Private Helpers (Background Work)

    // MARK: - Data Validation and Integrity

    /// Posts a notification when skill assignments change
    func notifyAssignmentChange() {
        // Defer notification to avoid state modification during view updates
        DispatchQueue.main.async {
            NotificationCenter.default.post(name: .skillAssignmentChanged, object: nil)
        }
    }

    // MARK: - Stunt Group Assignment

    /// Assign stunt groups to all stunt/toss skills in a routine
    func assignStuntGroupsToRoutine(_ routine: Routine) async {
        await withLoading(operation: {
            try await self.coreDataService.performInBackgroundAndSave { _ in
                guard let routineInContext = self.context.object(with: routine.objectID) as? Routine
                else { return () }
                let skillService = SkillManagementService(context: self.context)
                skillService.assignStuntGroupsToExistingSkills(in: routineInContext)
                skillService.ensureOneSkillPerGroup(in: routineInContext)
                return ()
            }
        })
    }

    // MARK: - Error Handling
    // Error handling is now provided by BaseViewModelImpl
}
