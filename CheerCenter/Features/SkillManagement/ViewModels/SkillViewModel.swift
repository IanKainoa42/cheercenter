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
final class SkillViewModel: ObservableObject, BaseViewModel, SkillViewModelProtocol {
    @Published var viewState = ViewState()
    internal let coreDataService: BaseCoreDataService

    // MARK: - Initialization
    
    init(coreDataService: BaseCoreDataService? = nil) {
        self.coreDataService = coreDataService ?? BaseCoreDataService()
        NotificationCenter.default.addObserver(self, selector: #selector(officialSkillsDidUpdate), name: OfficialSkillsData.skillsDidUpdateNotification, object: nil)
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
            throw NSError(domain: "SkillViewModel", code: 1_001, userInfo: [NSLocalizedDescriptionKey: "Failed to create \(entityName) entity"])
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
    
    static let difficultyLevels = ["Level Appropriate", "Advanced Level Appropriate", "Elite Level Appropriate"]
    
    // Cache for skill type checks to avoid expensive lookups
    private var stuntSkillCache: Set<String> = []
    private var tossSkillCache: Set<String> = []
    private var cacheInitialized = false
    private var cacheInitializing = false
    private var cacheError: String?
    
    // MARK: - Skill Management
    
    func addSkill(
        to section: NSManagedObject,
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
        to section: NSManagedObject,
        name: String,
        difficulty: String,
        sequenceSkills: String,
        context: NSManagedObjectContext,
        categoryName: String? = nil
    ) {
        // Basic validation
        if let validationError = ValidationUtils.validateNotEmpty(sequenceSkills, fieldName: "Sequence skills") {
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
    
    func deleteSkill(_ skill: NSManagedObject, context: NSManagedObjectContext) {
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
        to section: NSManagedObject,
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
                    
                    let skill = try self.createEntity(
                        entityName: "Skill",
                        context: context
                    ) { skill in
                        // Use typed property access for better type safety
                        skill.setValue(UUID(), forKey: "id")
                        skill.setValue(name, forKey: "name")
                        skill.setValue(difficulty, forKey: "difficulty")
                        skill.setValue(isSequence, forKey: "isSequence")
                        skill.setValue(false, forKey: "isSpecialized")
                        skill.setValue(sequenceSkills, forKey: "sequenceSkills")
                        skill.setValue(section, forKey: "section")
                        
                        // Assign category if provided
                        if let categoryName = categoryName {
                            let category = self.getCategory(by: categoryName)
                            skill.setValue(category, forKey: "category")
                        }
                    }
                    
                    // Use Core Data generated method for relationship management
                    let skills = section.mutableSetValue(forKey: "skills")
                    skills.add(skill)
                    
                    return skill
                }
            })
        }
    }
    
    // MARK: - Athlete Assignment
    
    func assignAthlete(_ athlete: NSManagedObject, to skill: NSManagedObject, context: NSManagedObjectContext) {
        // Validate that this is not a stunt/toss skill before allowing individual athlete assignment
        if let skillObject = skill as? Skill, isStuntOrTossSkill(skillObject) {
            print("🚫 Cannot assign individual athlete to stunt/toss skill: \(skill.value(forKey: "name") ?? "Unknown")")
            return
        }
        
        Task {
            await withLoading(operation: {
                try await self.coreDataService.performInBackgroundAndSave { _ in
                    let skillInContext = context.object(with: skill.objectID)
                    let athleteInContext = context.object(with: athlete.objectID)
                    
                    // Use Core Data generated methods for relationship management
                    let skillAthletes = skillInContext.mutableSetValue(forKey: "athletes")
                    skillAthletes.add(athleteInContext)
                    
                    return true
                }
            }, onSuccess: { (_: Bool) in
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
        guard !cacheInitialized, !cacheInitializing, OfficialSkillsData.shared.isDataReady else { return }
        
        cacheInitializing = true
        cacheError = nil
        
        // Use the synchronous, non-blocking methods now that we know the data is ready.
        let allSkills = OfficialSkillsData.shared.getAllSkillsSync()
        
        self.stuntSkillCache = Set(allSkills.filter { OfficialSkillsData.shared.isStuntSkill($0.name) }.map { $0.name })
        self.tossSkillCache = Set(allSkills.filter { OfficialSkillsData.shared.isTossSkill($0.name) }.map { $0.name })
        self.cacheInitialized = true
        self.cacheInitializing = false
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
              let categoryName = category.value(forKey: "name") as? String else {
            return false
        }
        return categoryName == "Stunt" || categoryName == "Stunts"
    }
    
    /// Check if a skill is a toss skill based on its Core Data category
    func isTossSkillByCategory(_ skill: Skill) -> Bool {
        guard let category = skill.category,
              let categoryName = category.value(forKey: "name") as? String else {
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
           let categoryName = category.value(forKey: "name") as? String {
            if SkillCategoryConstants.isStuntCategory(categoryName) || SkillCategoryConstants.isTossCategory(categoryName) {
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
        if name.contains("stunt") ||
            name.contains("pyramid") ||
            name.contains("liberty") ||
            name.contains("cupie") ||
            name.contains("basket") ||
            name.contains("toss") ||
            name.contains("rewind") ||
            name.contains("ball up") {
            return true
        }
        
        return false
    }
    
    func unassignAthlete(_ athlete: NSManagedObject, from skill: NSManagedObject, context: NSManagedObjectContext) {
        Task {
            await withLoading(operation: {
                try await self.coreDataService.performInBackgroundAndSave { _ in
                    let skillInContext = context.object(with: skill.objectID)
                    let athleteInContext = context.object(with: athlete.objectID)
                    
                    // Use Core Data generated methods for relationship management
                    let skillAthletes = skillInContext.mutableSetValue(forKey: "athletes")
                    skillAthletes.remove(athleteInContext)
                    
                    return true
                }
            }, onSuccess: { (_: Bool) in
                self.notifyAssignmentChange()
            })
        }
    }
    
    func isAthleteAssigned(_ athlete: NSManagedObject, to skill: NSManagedObject) -> Bool {
        guard let athletes = skill.value(forKey: "athletes") as? NSSet else { return false }
        return athletes.contains(athlete)
    }
    
    // MARK: - Stunt Group Assignment
    
    func assignStuntGroup(_ stuntGroup: NSManagedObject, to skill: NSManagedObject, context: NSManagedObjectContext) {
        Task {
            await withLoading(operation: {
                try await self.coreDataService.performInBackgroundAndSave { _ in
                    let skillInContext = context.object(with: skill.objectID)
                    let stuntGroupInContext = context.object(with: stuntGroup.objectID)
                    
                    let skillStuntGroups = skillInContext.mutableSetValue(forKey: "stuntGroups")
                    skillStuntGroups.add(stuntGroupInContext)
                    return true
                }
            }, onSuccess: { (_: Bool) in
                self.notifyAssignmentChange()
            })
        }
    }

    func unassignStuntGroup(_ stuntGroup: NSManagedObject, from skill: NSManagedObject, context: NSManagedObjectContext) {
        Task {
            await withLoading(operation: {
                try await self.coreDataService.performInBackgroundAndSave { _ in
                    let skillInContext = context.object(with: skill.objectID)
                    let stuntGroupInContext = context.object(with: stuntGroup.objectID)
                    let skillStuntGroups = skillInContext.mutableSetValue(forKey: "stuntGroups")
                    skillStuntGroups.remove(stuntGroupInContext)
                    return true
                }
            }, onSuccess: { (_: Bool) in
                self.notifyAssignmentChange()
            })
        }
    }
    
    func isStuntGroupAssigned(_ stuntGroup: NSManagedObject, to skill: NSManagedObject) -> Bool {
        guard let stuntGroups = skill.value(forKey: "stuntGroups") as? NSSet else { return false }
        return stuntGroups.contains(stuntGroup)
    }
    
    // MARK: - Stunt Group Assignment Convenience Methods (Typed)
    
    func assignStuntGroup(_ group: StuntGroup, to skill: Skill, context: NSManagedObjectContext) {
        assignStuntGroup(group as NSManagedObject, to: skill as NSManagedObject, context: context)
    }
    
    func unassignStuntGroup(_ group: StuntGroup, from skill: Skill, context: NSManagedObjectContext) {
        unassignStuntGroup(group as NSManagedObject, from: skill as NSManagedObject, context: context)
    }

    // MARK: - Official Skills
    
    // Official skills methods moved to SkillViewModel+Official.swift
    
    // MARK: - Skill Updates
    
    func updateSkill(
        _ skill: NSManagedObject,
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
                    let skillInContext = context.object(with: skill.objectID)
                    
                    // Use typed property access for better type safety
                    skillInContext.setValue(difficulty, forKey: "difficulty")

                    if isNameCustomized {
                        skillInContext.setValue(name, forKey: "name")
                    } else {
                        skillInContext.setValue(self.getDefaultNameForDifficulty(difficulty), forKey: "name")
                    }
                    
                    return true
                }
            })
        }
    }
    
    func replaceSkill(_ skill: NSManagedObject, with officialSkill: [String: Any], context: NSManagedObjectContext) {
        Task {
            await withLoading(operation: {
                try await self.coreDataService.performInBackgroundAndSave { context in
                    let skillInContext = context.object(with: skill.objectID)

                    // Use typed property access for better type safety
                    skillInContext.setValue(officialSkill["name"], forKey: "name")
                    skillInContext.setValue(officialSkill["difficulty"], forKey: "difficulty")
                    skillInContext.setValue(officialSkill["isSequence"] as? Bool ?? false, forKey: "isSequence")
                    skillInContext.setValue(officialSkill["sequenceSkills"], forKey: "sequenceSkills")
                    
                    if let categoryName = officialSkill["category"] as? String {
                        let request: NSFetchRequest<NSManagedObject> = NSFetchRequest(entityName: "Category")
                        request.predicate = NSPredicate(format: "name == %@", categoryName)
                        if let category = try? context.fetch(request).first {
                            skillInContext.setValue(category, forKey: "category")
                        }
                    }
                    
                    return true
                }
            })
        }
    }
    
    // MARK: - Helper Methods
    
    func getSequenceSkillCounts(for skill: NSManagedObject) -> [String: Int] {
        guard let isSequence = skill.value(forKey: "isSequence") as? Bool,
              isSequence,
              let sequenceSkills = skill.value(forKey: "sequenceSkills") as? String else { return [:] }
        return parseSequenceSkills(sequenceSkills)
    }
    
    /// Get the total number of skill instances (athletes assigned to skills)
    func getTotalSkillInstances(for skills: [NSManagedObject]) -> Int {
        skills.reduce(0) { total, skill in
            let athletes = skill.value(forKey: "athletes") as? NSSet
            return total + (athletes?.count ?? 0)
        }
    }
    
    /// Get the number of skill instances for a single skill
    func getSkillInstances(for skill: NSManagedObject) -> Int {
        let athletes = skill.value(forKey: "athletes") as? NSSet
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
    func getSkillsForCategory(_ category: NSManagedObject) -> [NSManagedObject] {
        let request: NSFetchRequest<NSManagedObject> = NSFetchRequest(entityName: "Skill")
        request.predicate = NSPredicate(format: "category == %@", category)
        return (try? viewContext.fetch(request)) ?? []
    }
    
    /// Assign a category to a skill
    func assignCategoryToSkill(_ skill: NSManagedObject, category: NSManagedObject) {
        Task {
            await withLoading(operation: {
                try await self.coreDataService.performInBackgroundAndSave { _ in
                    let skillInContext = self.context.object(with: skill.objectID)
                    let categoryInContext = self.context.object(with: category.objectID)
                    skillInContext.setValue(categoryInContext, forKey: "category")
                    return ()
                }
            })
        }
    }
    
    /// Get categories for a routine
    func getCategoriesForRoutine(_ routine: NSManagedObject) -> [NSManagedObject] {
        let categories = routine.mutableSetValue(forKey: "categories")
        return categories.allObjects as? [NSManagedObject] ?? []
    }
    
    /// Get categories for a section
    func getCategoriesForSection(_ section: NSManagedObject) -> [NSManagedObject] {
        let categories = section.mutableSetValue(forKey: "categories")
        return categories.allObjects as? [NSManagedObject] ?? []
    }
    
    /// Add a category to a routine
    func addCategoryToRoutine(_ category: NSManagedObject, routine: NSManagedObject) {
        Task {
            await withLoading(operation: {
                try await self.coreDataService.performInBackgroundAndSave { _ in
                    let routineInContext = self.context.object(with: routine.objectID)
                    let categoryInContext = self.context.object(with: category.objectID)
                    let categories = routineInContext.mutableSetValue(forKey: "categories")
                    categories.add(categoryInContext)
                    return ()
                }
            })
        }
    }
    
    /// Add a category to a section
    func addCategoryToSection(_ category: NSManagedObject, section: NSManagedObject) {
        Task {
            await withLoading(operation: {
                try await self.coreDataService.performInBackgroundAndSave { _ in
                    let sectionInContext = self.context.object(with: section.objectID)
                    let categoryInContext = self.context.object(with: category.objectID)
                    let categories = sectionInContext.mutableSetValue(forKey: "categories")
                    categories.add(categoryInContext)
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
    func assignStuntGroupsToRoutine(_ routine: NSManagedObject) async {
        await withLoading(operation: {
            try await self.coreDataService.performInBackgroundAndSave { _ in
                guard let routineInContext = self.context.object(with: routine.objectID) as? Routine else { return () }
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
