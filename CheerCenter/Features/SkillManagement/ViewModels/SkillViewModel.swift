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
class SkillViewModel: ObservableObject {
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    let coreDataService: NSManagedObjectContext
    
    init(coreDataService: NSManagedObjectContext? = nil) {
        // Use the provided context or get the main context from PersistenceController
        if let providedContext = coreDataService {
            self.coreDataService = providedContext
        } else {
            // Get the main context from PersistenceController to ensure proper setup
            self.coreDataService = PersistenceController.shared.container.viewContext
        }
    }
    
    // MARK: - BaseViewModel Methods
    
    func clearError() {
        errorMessage = nil
    }
    
    func setLoading(_ loading: Bool) {
        isLoading = loading
        if loading {
            clearError()
        }
    }
    
    func setError(_ message: String) {
        errorMessage = message
        isLoading = false
    }
    
    func validateNotEmpty(_ value: String, fieldName: String) -> String? {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "\(fieldName) cannot be empty" : nil
    }
    
    func performCoreDataOperationAndSave<T>(
        operation: @escaping (NSManagedObjectContext) throws -> T,
        onSuccess: @escaping (T) -> Void = { _ in },
        onError: @escaping (Error) -> Void = { _ in }
    ) async {
        setLoading(true)
        
        // Use background context for thread safety
        do {
            let result = try await BackgroundContextPool.shared.performWithBackgroundContextAndSave(operation: operation)
            onSuccess(result)
            setLoading(false)
        } catch {
            setError("Database operation failed: \(error.localizedDescription)")
            onError(error)
        }
    }
    
    // MARK: - Skill-Specific Methods
    
    func createEntity<T: NSManagedObject>(
        entityName: String,
        context: NSManagedObjectContext,
        configure: (T) -> Void
    ) throws -> T {
        guard let entity = NSEntityDescription.entity(forEntityName: entityName, in: context) else {
            throw NSError(domain: "SkillViewModel", code: 1001, userInfo: [NSLocalizedDescriptionKey: "Failed to create \(entityName) entity"])
        }
        
        let object = T(entity: entity, insertInto: context)
        configure(object)
        return object
    }
    
    // CategoryService integration for skill categorization
    private func getCategory(by name: String) -> NSManagedObject? {
        let request: NSFetchRequest<NSManagedObject> = NSFetchRequest(entityName: "Category")
        request.predicate = NSPredicate(format: "name == %@", name)
        return try? coreDataService.fetch(request).first
    }
    
    func getAllCategories() -> [NSManagedObject] {
        let request: NSFetchRequest<NSManagedObject> = NSFetchRequest(entityName: "Category")
        request.sortDescriptors = [NSSortDescriptor(key: "displayOrder", ascending: true)]
        return (try? coreDataService.fetch(request)) ?? []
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
        if let validationError = validateNotEmpty(sequenceSkills, fieldName: "Sequence skills") {
            setError(validationError)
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
            await performCoreDataOperationAndSave(
                operation: { context in
                    // Get the object in the current context before deleting
                    let skillInContext = context.object(with: skill.objectID)
                    context.delete(skillInContext)
                    return true
                }
            )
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
        if let validationError = validateNotEmpty(name, fieldName: "Skill name") {
            setError(validationError)
            return
        }
        
        Task {
            await performCoreDataOperationAndSave(
                operation: { context in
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
            )
        }
    }
    
    // MARK: - Athlete Assignment
    
    func assignAthlete(_ athlete: NSManagedObject, to skill: NSManagedObject, context: NSManagedObjectContext) {
        Task {
            await performCoreDataOperationAndSave(
                operation: { context in
                    let skillInContext = context.object(with: skill.objectID)
                    let athleteInContext = context.object(with: athlete.objectID)
                    
                    // Use Core Data generated methods for relationship management
                    let skillAthletes = skillInContext.mutableSetValue(forKey: "athletes")
                    skillAthletes.add(athleteInContext)
                    
                    return true
                },
                onSuccess: { _ in
                    self.notifyAssignmentChange()
                }
            )
        }
    }
    
    
    // MARK: - Classification Helpers
    
    private func initializeCacheIfNeeded() {
        guard !cacheInitialized && !cacheInitializing else { return }
        
        cacheInitializing = true
        cacheError = nil
        
        // Use the async version to avoid blocking the main thread
        Task {
        let allSkills: [(name: String, category: String)] = [] // OfficialSkillsData integration will be implemented when needed
        
        await MainActor.run { [weak self] in
            guard let self = self else { return }
            
            self.stuntSkillCache = Set(allSkills.filter { $0.category.hasPrefix("Stunts") }.map { $0.name })
            self.tossSkillCache = Set(allSkills.filter { $0.category == "Tosses" }.map { $0.name })
            self.cacheInitialized = true
            self.cacheInitializing = false
            self.cacheError = nil
        }
        }
    }
    
    func isStuntSkill(_ skillName: String) -> Bool {
        initializeCacheIfNeeded()
        // If cache is not ready yet or has error, return false (safe default)
        guard cacheInitialized && cacheError == nil else { return false }
        return stuntSkillCache.contains(skillName)
    }
    
    func isTossSkill(_ skillName: String) -> Bool {
        initializeCacheIfNeeded()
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
    
    /// Check if a skill is a stunt/toss skill using both cache and Core Data category
    func isStuntOrTossSkill(_ skill: Skill) -> Bool {
        // First try the cache-based method
        if let skillName = skill.name {
            if isStuntSkill(skillName) || isTossSkill(skillName) {
                return true
            }
        }
        
        // Fallback to Core Data category check
        return isStuntSkillByCategory(skill) || isTossSkillByCategory(skill)
    }
    
    func unassignAthlete(_ athlete: NSManagedObject, from skill: NSManagedObject, context: NSManagedObjectContext) {
        Task {
            await performCoreDataOperationAndSave(
                operation: { context in
                    let skillInContext = context.object(with: skill.objectID)
                    let athleteInContext = context.object(with: athlete.objectID)
                    
                    // Use Core Data generated methods for relationship management
                    let skillAthletes = skillInContext.mutableSetValue(forKey: "athletes")
                    skillAthletes.remove(athleteInContext)
                    
                    return true
                },
                onSuccess: { _ in
                    self.notifyAssignmentChange()
                }
            )
        }
    }
    
    
    func isAthleteAssigned(_ athlete: NSManagedObject, to skill: NSManagedObject) -> Bool {
        guard let athletes = skill.value(forKey: "athletes") as? NSSet else { return false }
        return athletes.contains(athlete)
    }
    
    // MARK: - Stunt Group Assignment
    
    func assignStuntGroup(_ stuntGroup: NSManagedObject, to skill: NSManagedObject, context: NSManagedObjectContext) {
        Task {
            await performCoreDataOperationAndSave(
                operation: { backgroundContext in
                    let skillInContext = backgroundContext.object(with: skill.objectID)
                    let stuntGroupInContext = backgroundContext.object(with: stuntGroup.objectID)
                    
                    let skillStuntGroups = skillInContext.mutableSetValue(forKey: "stuntGroups")
                    skillStuntGroups.add(stuntGroupInContext)
                    return true
                },
                onSuccess: { _ in
                    self.notifyAssignmentChange()
                }
            )
        }
    }

    func unassignStuntGroup(_ stuntGroup: NSManagedObject, from skill: NSManagedObject, context: NSManagedObjectContext) {
        Task {
            await performCoreDataOperationAndSave(
                operation: { backgroundContext in
                    let skillInContext = backgroundContext.object(with: skill.objectID)
                    let stuntGroupInContext = backgroundContext.object(with: stuntGroup.objectID)
                    let skillStuntGroups = skillInContext.mutableSetValue(forKey: "stuntGroups")
                    skillStuntGroups.remove(stuntGroupInContext)
                    return true
                },
                onSuccess: { _ in
                    self.notifyAssignmentChange()
                }
            )
        }
    }
    
    func isStuntGroupAssigned(_ stuntGroup: NSManagedObject, to skill: NSManagedObject) -> Bool {
        guard let stuntGroups = skill.value(forKey: "stuntGroups") as? NSSet else { return false }
        return stuntGroups.contains(stuntGroup)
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
        if let validationError = validateNotEmpty(name, fieldName: "Skill name") {
            setError(validationError)
            return
        }
        
        Task {
            await performCoreDataOperationAndSave(
                operation: { context in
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
            )
        }
    }
    
    func replaceSkill(_ skill: NSManagedObject, with officialSkill: [String: Any], context: NSManagedObjectContext) {
        Task {
            await performCoreDataOperationAndSave(
                operation: { context in
                    let skillInContext = context.object(with: skill.objectID)

                    // Use typed property access for better type safety
                    skillInContext.setValue(officialSkill["name"], forKey: "name")
                    skillInContext.setValue(officialSkill["difficulty"], forKey: "difficulty")
                    skillInContext.setValue(officialSkill["isSequence"] as? Bool ?? false, forKey: "isSequence")
                    skillInContext.setValue(officialSkill["sequenceSkills"], forKey: "sequenceSkills")
                    
                    return true
                }
            )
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
        return (try? coreDataService.fetch(request)) ?? []
    }
    
    /// Assign a category to a skill
    func assignCategoryToSkill(_ skill: NSManagedObject, category: NSManagedObject) {
        Task {
            await performCoreDataOperationAndSave(
                operation: { context in
                    let skillInContext = context.object(with: skill.objectID)
                    let categoryInContext = context.object(with: category.objectID)
                    skillInContext.setValue(categoryInContext, forKey: "category")
                    return ()
                }
            )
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
            await performCoreDataOperationAndSave(
                operation: { context in
                    let routineInContext = context.object(with: routine.objectID)
                    let categoryInContext = context.object(with: category.objectID)
                    let categories = routineInContext.mutableSetValue(forKey: "categories")
                    categories.add(categoryInContext)
                    return ()
                }
            )
        }
    }
    
    /// Add a category to a section
    func addCategoryToSection(_ category: NSManagedObject, section: NSManagedObject) {
        Task {
            await performCoreDataOperationAndSave(
                operation: { context in
                    let sectionInContext = context.object(with: section.objectID)
                    let categoryInContext = context.object(with: category.objectID)
                    let categories = sectionInContext.mutableSetValue(forKey: "categories")
                    categories.add(categoryInContext)
                    return ()
                }
            )
        }
    }
    
    // MARK: - Private Helpers (Background Work)
    
    // MARK: - Data Validation and Integrity
    
    /// Posts a notification when skill assignments change
    func notifyAssignmentChange() {
        NotificationCenter.default.post(name: .skillAssignmentChanged, object: nil)
    }
    
    // MARK: - Stunt Group Assignment
    
    /// Assign stunt groups to all stunt/toss skills in a routine
    func assignStuntGroupsToRoutine(_ routine: NSManagedObject) async {
        await performCoreDataOperationAndSave(
            operation: { context in
                guard let routineInContext = context.object(with: routine.objectID) as? Routine else { return () }
                let skillService = SkillManagementService(context: context)
                skillService.assignStuntGroupsToExistingSkills(in: routineInContext)
                skillService.ensureOneSkillPerGroup(in: routineInContext)
                return ()
            }
        )
    }
    
    // MARK: - Stunt Group Assignment
    
    /// Assign stunt groups to all stunt/toss skills in a routine
    func assignStuntGroupsToRoutine(_ routine: NSManagedObject) async {
        await performCoreDataOperationAndSave(
            operation: { context in
                guard let routineInContext = context.object(with: routine.objectID) as? Routine else { return () }
                let skillService = SkillManagementService(context: context)
                skillService.assignStuntGroupsToExistingSkills(in: routineInContext)
                skillService.ensureOneSkillPerGroup(in: routineInContext)
                return ()
            }
        )
    }

// MARK: - Error Handling
// Error handling is now provided by BaseViewModelImpl
}
