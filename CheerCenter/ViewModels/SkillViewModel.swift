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
class SkillViewModel: BaseViewModelImpl {
    override init(coreDataService: BaseCoreDataService? = nil) {
        super.init(coreDataService: coreDataService)
    }
    
    // CategoryService integration for skill categorization
    private func getCategory(by name: String) -> NSManagedObject? {
        let request: NSFetchRequest<NSManagedObject> = NSFetchRequest(entityName: "Category")
        request.predicate = NSPredicate(format: "name == %@", name)
        return try? coreDataService.context.fetch(request).first
    }
    
    func getAllCategories() -> [NSManagedObject] {
        let request: NSFetchRequest<NSManagedObject> = NSFetchRequest(entityName: "Category")
        request.sortDescriptors = [NSSortDescriptor(key: "displayOrder", ascending: true)]
        return (try? coreDataService.context.fetch(request)) ?? []
    }
    // Removed complex service dependencies for now to fix basic functionality
    
    let difficultyLevels = ["Level Appropriate", "Advanced Level Appropriate", "Elite Level Appropriate"]
    
    // Cache for skill type checks to avoid expensive lookups
    private var stuntSkillCache: Set<String> = []
    private var tossSkillCache: Set<String> = []
    private var cacheInitialized = false
    private var cacheInitializing = false
    
    // MARK: - Skill Management
    
    func addSkill(
        to section: NSManagedObject,
        name: String,
        difficulty: String,
        context: NSManagedObjectContext,
        categoryName: String? = nil
    ) {
        // Basic validation
        if let validationError = validateNotEmpty(name, fieldName: "Skill name") {
            setError(validationError)
            return
        }
        
        Task {
            await performCoreDataOperationAndSave(
                operation: { context in
                    let sectionInContext = context.object(with: section.objectID)
                    
                    let skill = try self.coreDataService.createEntity(
                        entityName: "Skill",
                        context: context
                    ) { skill in
                        guard let skill = skill as? Skill else { return }
                        
                        // Use typed property access for better type safety
                        skill.id = UUID()
                        skill.name = name
                        skill.difficulty = difficulty
                        skill.isSequence = false
                        skill.isSpecialized = false
                        skill.section = sectionInContext as? Section
                        
                        // Assign category if provided
                        if let categoryName = categoryName {
                            let category = self.getCategory(by: categoryName)
                            skill.setValue(category, forKey: "category")
                        }
                    }
                    
                    let skills = sectionInContext.mutableSetValue(forKey: "skills")
                    skills.add(skill)
                    
                    return skill
                }
            )
        }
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
        if let validationError = validateNotEmpty(name, fieldName: "Skill name") {
            setError(validationError)
            return
        }
        
        if let validationError = validateNotEmpty(sequenceSkills, fieldName: "Sequence skills") {
            setError(validationError)
            return
        }
        
        Task {
            await performCoreDataOperationAndSave(
                operation: { context in
                    let sectionInContext = context.object(with: section.objectID)
                    
                    let skill = try self.coreDataService.createEntity(
                        entityName: "Skill",
                        context: context
                    ) { skill in
                        guard let skill = skill as? Skill else { return }
                        
                        // Use typed property access for better type safety
                        skill.id = UUID()
                        skill.name = name
                        skill.difficulty = difficulty
                        skill.isSequence = true
                        skill.isSpecialized = false
                        skill.sequenceSkills = sequenceSkills
                        skill.section = sectionInContext as? Section
                        
                        // Assign category if provided
                        if let categoryName = categoryName {
                            let category = self.getCategory(by: categoryName)
                            skill.setValue(category, forKey: "category")
                        }
                    }
                    
                    let skills = sectionInContext.mutableSetValue(forKey: "skills")
                    skills.add(skill)
                    
                    return skill
                }
            )
        }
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
    
    // MARK: - Athlete Assignment
    
    func assignAthlete(_ athlete: NSManagedObject, to skill: NSManagedObject, context: NSManagedObjectContext) {
        Task {
            await performCoreDataOperationAndSave(
                operation: { context in
                    let skillInContext = context.object(with: skill.objectID)
                    let athleteInContext = context.object(with: athlete.objectID)
                    
                    // Add athlete to skill's athletes relationship
                    let skillAthletes = skillInContext.mutableSetValue(forKey: "athletes")
                    skillAthletes.add(athleteInContext)
                    
                    // Add skill to athlete's skills relationship (bidirectional)
                    let athleteSkills = athleteInContext.mutableSetValue(forKey: "skills")
                    athleteSkills.add(skillInContext)
                    
                    return true
                },
                onSuccess: { _ in
                    self.notifyAssignmentChange()
                }
            )
        }
    }
    
    /// Synchronous version for immediate gesture operations
    func assignAthleteSync(_ athlete: NSManagedObject, to skill: NSManagedObject, context: NSManagedObjectContext) {
        do {
            let skillInContext = context.object(with: skill.objectID)
            let athleteInContext = context.object(with: athlete.objectID)
            
            // Add athlete to skill's athletes relationship
            let skillAthletes = skillInContext.mutableSetValue(forKey: "athletes")
            skillAthletes.add(athleteInContext)
            
            // Add skill to athlete's skills relationship (bidirectional)
            let athleteSkills = athleteInContext.mutableSetValue(forKey: "skills")
            athleteSkills.add(skillInContext)
            
            // Ensure relationship integrity
            ensureRelationshipIntegrity(athlete: athleteInContext, skill: skillInContext, context: context)
            
            try context.save()
            notifyAssignmentChange()
        } catch {
            print("❌ Failed to assign athlete: \(error)")
        }
    }
    
    // MARK: - Classification Helpers
    
    private func initializeCacheIfNeeded() {
        guard !cacheInitialized && !cacheInitializing else { return }
        
        cacheInitializing = true
        
        // Use the async version to avoid blocking the main thread
        Task {
            let allSkills = await OfficialSkillsData.shared.getAllSkills()
            
            await MainActor.run { [weak self] in
                guard let self = self else { return }
                
                self.stuntSkillCache = Set(allSkills.filter { $0.category.hasPrefix("Stunts") }.map { $0.name })
                self.tossSkillCache = Set(allSkills.filter { $0.category == "Tosses" }.map { $0.name })
                self.cacheInitialized = true
                self.cacheInitializing = false
            }
        }
    }
    
    func isStuntSkill(_ skillName: String) -> Bool {
        initializeCacheIfNeeded()
        // If cache is not ready yet, return false (safe default)
        guard cacheInitialized else { return false }
        return stuntSkillCache.contains(skillName)
    }
    
    func isTossSkill(_ skillName: String) -> Bool {
        initializeCacheIfNeeded()
        // If cache is not ready yet, return false (safe default)
        guard cacheInitialized else { return false }
        return tossSkillCache.contains(skillName)
    }
    
    func unassignAthlete(_ athlete: NSManagedObject, from skill: NSManagedObject, context: NSManagedObjectContext) {
        Task {
            await performCoreDataOperationAndSave(
                operation: { context in
                    let skillInContext = context.object(with: skill.objectID)
                    let athleteInContext = context.object(with: athlete.objectID)
                    
                    // Remove athlete from skill's athletes relationship
                    let skillAthletes = skillInContext.mutableSetValue(forKey: "athletes")
                    skillAthletes.remove(athleteInContext)
                    
                    // Remove skill from athlete's skills relationship (bidirectional)
                    let athleteSkills = athleteInContext.mutableSetValue(forKey: "skills")
                    athleteSkills.remove(skillInContext)
                    
                    return true
                },
                onSuccess: { _ in
                    self.notifyAssignmentChange()
                }
            )
        }
    }
    
    /// Synchronous version for immediate gesture operations
    func unassignAthleteSync(_ athlete: NSManagedObject, from skill: NSManagedObject, context: NSManagedObjectContext) {
        do {
            let skillInContext = context.object(with: skill.objectID)
            let athleteInContext = context.object(with: athlete.objectID)
            
            // Remove athlete from skill's athletes relationship
            let skillAthletes = skillInContext.mutableSetValue(forKey: "athletes")
            skillAthletes.remove(athleteInContext)
            
            // Remove skill from athlete's skills relationship (bidirectional)
            let athleteSkills = athleteInContext.mutableSetValue(forKey: "skills")
            athleteSkills.remove(skillInContext)
            
            try context.save()
            notifyAssignmentChange()
        } catch {
            print("❌ Failed to unassign athlete: \(error)")
        }
    }
    
    func isAthleteAssigned(_ athlete: NSManagedObject, to skill: NSManagedObject) -> Bool {
        guard let skill = skill as? Skill,
              let athletes = skill.athletes else { return false }
        return athletes.contains(athlete)
    }
    
    // MARK: - Stunt Group Assignment
    
    func assignStuntGroup(_ stuntGroup: NSManagedObject, to skill: NSManagedObject, context: NSManagedObjectContext) {
        Task {
            await performCoreDataOperationAndSave(
                operation: { backgroundContext in
                    let skillInContext = backgroundContext.object(with: skill.objectID)
                    let stuntGroupInContext = backgroundContext.object(with: stuntGroup.objectID)
                    
                    if let skill = skillInContext as? Skill,
                       let stuntGroup = stuntGroupInContext as? StuntGroup {
                        skill.addToStuntGroups(stuntGroup)
                        return true
                    }
                    return false
                },
                onSuccess: { _ in
                    // Refresh the main context to ensure UI updates
                    Task { @MainActor in
                        context.refreshAllObjects()
                        self.notifyAssignmentChange()
                    }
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
                    if let skill = skillInContext as? Skill,
                       let stuntGroup = stuntGroupInContext as? StuntGroup {
                        skill.removeFromStuntGroups(stuntGroup)
                    }
                    return true
                },
                onSuccess: { _ in
                    // Refresh the main context to ensure UI updates
                    Task { @MainActor in
                        context.refreshAllObjects()
                        self.notifyAssignmentChange()
                    }
                }
            )
        }
    }
    
    func isStuntGroupAssigned(_ stuntGroup: NSManagedObject, to skill: NSManagedObject) -> Bool {
        guard let skill = skill as? Skill,
              let stuntGroup = stuntGroup as? StuntGroup else { return false }
        return skill.stuntGroups?.contains(stuntGroup) ?? false
    }

    // MARK: - Bulk Assignment

    func bulkAssignStuntGroups(_ stuntGroups: [NSManagedObject], to skills: [NSManagedObject], context: NSManagedObjectContext) {
        Task {
            await performCoreDataOperationAndSave(
                operation: { backgroundContext in
                    let skillIDs = skills.map { $0.objectID }
                    let stuntGroupIDs = stuntGroups.map { $0.objectID }
                    
                    for skillID in skillIDs {
                        let skillInContext = backgroundContext.object(with: skillID)
                        if let skill = skillInContext as? Skill {
                            for stuntGroupID in stuntGroupIDs {
                                let stuntGroupInContext = backgroundContext.object(with: stuntGroupID)
                                if let stuntGroup = stuntGroupInContext as? StuntGroup {
                                    skill.addToStuntGroups(stuntGroup)
                                }
                            }
                        }
                    }
                    return true
                },
                onSuccess: { _ in
                    Task { @MainActor in
                        context.refreshAllObjects()
                        self.notifyAssignmentChange()
                    }
                }
            )
        }
    }

    func bulkAssignAthletes(_ athletes: [NSManagedObject], to skills: [NSManagedObject], context: NSManagedObjectContext) {
        Task {
            await performCoreDataOperationAndSave(
                operation: { backgroundContext in
                    // Convert object IDs to avoid threading issues
                    let skillIDs = skills.map { $0.objectID }
                    let athleteIDs = athletes.map { $0.objectID }
                    
                    for skillID in skillIDs {
                        let skillInContext = backgroundContext.object(with: skillID)
                        let skillAthletes = skillInContext.mutableSetValue(forKey: "athletes")
                        
                        for athleteID in athleteIDs {
                            let athleteInContext = backgroundContext.object(with: athleteID)
                            
                            // Add athlete to skill's athletes relationship
                            skillAthletes.add(athleteInContext)
                            
                            // Add skill to athlete's skills relationship (bidirectional)
                            let athleteSkills = athleteInContext.mutableSetValue(forKey: "skills")
                            athleteSkills.add(skillInContext)
                        }
                    }
                    return true
                },
                onSuccess: { _ in
                    self.notifyAssignmentChange()
                }
            )
        }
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
                    guard let skill = skillInContext as? Skill else { return true }
                    
                    // Use typed property access for better type safety
                    skill.difficulty = difficulty

                    if isNameCustomized {
                        skill.name = name
                    } else {
                        skill.name = self.getDefaultNameForDifficulty(difficulty)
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
                    guard let skill = skillInContext as? Skill else { return true }

                    // Use typed property access for better type safety
                    skill.name = officialSkill["name"] as? String
                    skill.difficulty = officialSkill["difficulty"] as? String
                    skill.isSequence = officialSkill["isSequence"] as? Bool ?? false
                    skill.sequenceSkills = officialSkill["sequenceSkills"] as? String
                    
                    return true
                }
            )
        }
    }
    
    // MARK: - Helper Methods
    
    func getSequenceSkillCounts(for skill: NSManagedObject) -> [String: Int] {
        guard let skill = skill as? Skill,
              skill.isSequence,
              let sequenceSkills = skill.sequenceSkills else { return [:] }
        return parseSequenceSkills(sequenceSkills)
    }
    
    /// Get the total number of skill instances (athletes assigned to skills)
    func getTotalSkillInstances(for skills: [Skill]) -> Int {
        skills.reduce(0) { total, skill in
            total + (skill.athletes?.count ?? 0)
        }
    }
    
    /// Get the number of skill instances for a single skill
    func getSkillInstances(for skill: Skill) -> Int {
        skill.athletes?.count ?? 0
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
        return (try? coreDataService.context.fetch(request)) ?? []
    }
    
    /// Assign a category to a skill
    func assignCategoryToSkill(_ skill: Skill, category: NSManagedObject) {
        Task {
            await performCoreDataOperationAndSave(
                operation: { context in
                    let skillInContext = context.object(with: skill.objectID) as? Skill
                    let categoryInContext = context.object(with: category.objectID)
                    skillInContext?.setValue(categoryInContext, forKey: "category")
                    return ()
                }
            )
        }
    }
    
    /// Get categories for a routine
    func getCategoriesForRoutine(_ routine: Routine) -> [NSManagedObject] {
        let categories = routine.mutableSetValue(forKey: "categories")
        return categories.allObjects as? [NSManagedObject] ?? []
    }
    
    /// Get categories for a section
    func getCategoriesForSection(_ section: Section) -> [NSManagedObject] {
        let categories = section.mutableSetValue(forKey: "categories")
        return categories.allObjects as? [NSManagedObject] ?? []
    }
    
    /// Add a category to a routine
    func addCategoryToRoutine(_ category: NSManagedObject, routine: Routine) {
        // CategoryService.shared.addCategoryToRoutine(category, routine: routine)
    }
    
    /// Add a category to a section
    func addCategoryToSection(_ category: NSManagedObject, section: Section) {
        // CategoryService.shared.addCategoryToSection(category, section: section)
    }
    
    // Moved to SkillViewModel+Official.swift

    // MARK: - Private Helpers (Background Work)

    // Background helper moved to SkillViewModel+Official.swift
    
    // MARK: - Data Validation and Integrity
    
    /// Posts a notification when skill assignments change
    private func notifyAssignmentChange() {
        NotificationCenter.default.post(name: .skillAssignmentChanged, object: nil)
    }
    
    /// Validates that the athlete-skill relationship is properly maintained
    private func validateRelationshipIntegrity(athlete: NSManagedObject, skill: NSManagedObject) -> Bool {
        guard let skill = skill as? Skill,
              let athlete = athlete as? Athlete,
              let skillAthletes = skill.athletes,
              let athleteSkills = athlete.skills else {
            return false
        }
        
        // Check if athlete is in skill's athletes set
        let athleteInSkill = skillAthletes.contains(athlete)
        
        // Check if skill is in athlete's skills set
        let skillInAthlete = athleteSkills.contains(skill)
        
        // Both should be true or both should be false for consistency
        return athleteInSkill == skillInAthlete
    }
    
    /// Ensures relationship integrity by checking both sides of the relationship
    private func ensureRelationshipIntegrity(athlete: NSManagedObject, skill: NSManagedObject, context: NSManagedObjectContext) {
        let skillInContext = context.object(with: skill.objectID)
        let athleteInContext = context.object(with: athlete.objectID)
        
        let skillAthletes = skillInContext.mutableSetValue(forKey: "athletes")
        let athleteSkills = athleteInContext.mutableSetValue(forKey: "skills")
        
        // Ensure consistency: if athlete is in skill's athletes, skill should be in athlete's skills
        if skillAthletes.contains(athleteInContext) && !athleteSkills.contains(skillInContext) {
            athleteSkills.add(skillInContext)
        }
        
        // Ensure consistency: if skill is in athlete's skills, athlete should be in skill's athletes
        if athleteSkills.contains(skillInContext) && !skillAthletes.contains(athleteInContext) {
            skillAthletes.add(athleteInContext)
        }
    }
    
    func applyAttemptCountUpdate(in context: NSManagedObjectContext, skill: Skill, newCount: Int) -> Bool {
        skill.attemptCount = Int16(newCount)
        let existingAttempts = (skill.attempts as? Set<SkillAttempt>) ?? []
        if newCount > existingAttempts.count {
            for attemptIndex in (existingAttempts.count + 1)...newCount {
                let attempt = SkillAttempt(context: context)
                attempt.id = UUID()
                attempt.attemptNumber = Int16(attemptIndex)
                attempt.isAssigned = false
                attempt.skill = skill
            }
        } else if newCount < existingAttempts.count {
            let attemptsToRemove = existingAttempts
                .sorted { $0.attemptNumber < $1.attemptNumber }
                .dropFirst(newCount)
            for attempt in attemptsToRemove {
                if let attemptInContext = context.object(with: attempt.objectID) as? SkillAttempt {
                    context.delete(attemptInContext)
                }
            }
        }
        return true
    }

    func applyStuntGroupAssignment(
        in context: NSManagedObjectContext,
        skill: Skill,
        attemptNumber: Int,
        stuntGroup: StuntGroup?
    ) -> Bool {
        let attempts = (skill.attempts as? Set<SkillAttempt>) ?? []
        let attempt = attempts.first { $0.attemptNumber == attemptNumber } ?? {
            let newAttempt = SkillAttempt(context: context)
            newAttempt.id = UUID()
            newAttempt.attemptNumber = Int16(attemptNumber)
            newAttempt.skill = skill
            return newAttempt
        }()

        if let stuntGroup = stuntGroup {
            attempt.stuntGroup = context.object(with: stuntGroup.objectID) as? StuntGroup
            attempt.isAssigned = true
        } else {
            attempt.stuntGroup = nil
            attempt.isAssigned = false
        }
        return true
    }
    
    // public attempt accessors moved to SkillViewModel+Attempts.swift
    
// MARK: - Error Handling
// Error handling is now provided by BaseViewModelImpl
}

// moved to SkillViewModel+Performance.swift
