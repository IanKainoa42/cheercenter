import CoreData
import Foundation
import SwiftUI

@MainActor
class SkillViewModel: BaseViewModelImpl {
    // Removed complex service dependencies for now to fix basic functionality
    
    let difficultyLevels = ["Level Appropriate", "Advanced Level Appropriate", "Elite Level Appropriate"]
    
    // Cache for skill type checks to avoid expensive lookups
    private var stuntSkillCache: Set<String> = []
    private var tossSkillCache: Set<String> = []
    private var cacheInitialized = false
    private var cacheInitializing = false
    
    // MARK: - Skill Management
    
    func addSkill(to section: NSManagedObject, name: String, difficulty: String, context: NSManagedObjectContext) {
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
                        skill.setValue(UUID(), forKey: "id")
                        skill.setValue(name, forKey: "name")
                        skill.setValue(difficulty, forKey: "difficulty")
                        skill.setValue(sectionInContext, forKey: "section")
                    }
                    
                    let skills = sectionInContext.mutableSetValue(forKey: "skills")
                    skills.add(skill)
                    
                    return skill
                }
            )
        }
    }
    
    func addSkillSequence(to section: NSManagedObject, name: String, difficulty: String, sequenceSkills: String, context: NSManagedObjectContext) {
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
                        skill.setValue(UUID(), forKey: "id")
                        skill.setValue(name, forKey: "name")
                        skill.setValue(difficulty, forKey: "difficulty")
                        skill.setValue(true, forKey: "isSequence")
                        skill.setValue(sequenceSkills, forKey: "sequenceSkills")
                        skill.setValue(sectionInContext, forKey: "section")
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
                    context.delete(skill)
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
                    let athletes = skillInContext.mutableSetValue(forKey: "athletes")
                    athletes.add(athlete)
                    return true
                }
            )
        }
    }
    
    // MARK: - Classification Helpers
    
    private func initializeCacheIfNeeded() {
        guard !cacheInitialized && !cacheInitializing else { return }
        
        cacheInitializing = true
        
        // Use the async version to avoid blocking the main thread
        OfficialSkillsData.shared.getAllSkills { [weak self] (allSkills: [OfficialSkill]) in
            DispatchQueue.main.async {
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
                    let athletes = skillInContext.mutableSetValue(forKey: "athletes")
                    athletes.remove(athlete)
                    return true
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
                operation: { context in
                    let skillInContext = context.object(with: skill.objectID)
                    skillInContext.setValue(stuntGroup, forKey: "stuntGroup")
                    return true
                }
            )
        }
    }

    func unassignStuntGroup(_ stuntGroup: NSManagedObject, from skill: NSManagedObject, context: NSManagedObjectContext) {
        Task {
            await performCoreDataOperationAndSave(
                operation: { context in
                    let skillInContext = context.object(with: skill.objectID)
                    if let currentStuntGroup = skillInContext.value(forKey: "stuntGroup") as? NSManagedObject,
                       currentStuntGroup == stuntGroup {
                        skillInContext.setValue(nil, forKey: "stuntGroup")
                    }
                    return true
                }
            )
        }
    }
    
    func isStuntGroupAssigned(_ stuntGroup: NSManagedObject, to skill: NSManagedObject) -> Bool {
        guard let currentStuntGroup = skill.value(forKey: "stuntGroup") as? NSManagedObject else { return false }
        return currentStuntGroup == stuntGroup
    }
    
    // MARK: - Bulk Assignment
    
    func bulkAssignStuntGroups(_ stuntGroups: [NSManagedObject], to skills: [NSManagedObject], context: NSManagedObjectContext) {
        Task {
            await performCoreDataOperationAndSave(
                operation: { context in
                    for skill in skills {
                        if let firstGroup = stuntGroups.first {
                            let skillInContext = context.object(with: skill.objectID)
                            skillInContext.setValue(firstGroup, forKey: "stuntGroup")
                        }
                    }
                    return true
                }
            )
        }
    }

    func bulkAssignAthletes(_ athletes: [NSManagedObject], to skills: [NSManagedObject], context: NSManagedObjectContext) {
        Task {
            await performCoreDataOperationAndSave(
                operation: { context in
                    for skill in skills {
                        let skillInContext = context.object(with: skill.objectID)
                        let skillAthletes = skillInContext.mutableSetValue(forKey: "athletes")
                        for athlete in athletes {
                            skillAthletes.add(athlete)
                        }
                    }
                    return true
                }
            )
        }
    }
    
    // MARK: - Official Skills
    
    func addOfficialSkills(to section: NSManagedObject, level: Int, context: NSManagedObjectContext) {
        isLoading = true
        errorMessage = nil
        
        // Get skills asynchronously to avoid blocking the UI
        OfficialSkillsData.shared.getSkillsForLevel(level) { [weak self] (officialSkills: [OfficialSkill]) in
            guard let self = self else { return }
            let sectionID = section.objectID
            let backgroundContext = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
            backgroundContext.persistentStoreCoordinator = context.persistentStoreCoordinator
            
            backgroundContext.perform {
                do {
                    let sectionInContext = backgroundContext.object(with: sectionID)
                    
                    guard let skillEntity = NSEntityDescription.entity(forEntityName: "Skill", in: backgroundContext) else {
                        DispatchQueue.main.async {
                            self.errorMessage = "Failed to create Skill entity"
                            self.isLoading = false
                        }
                        return
                    }
                    
                    let skills = sectionInContext.mutableSetValue(forKey: "skills")
                    var addedCount = 0
                    
                    for officialSkill in officialSkills {
                        // Check if skill already exists to avoid duplicates
                        let existingSkills = skills.allObjects as? [NSManagedObject] ?? []
                        let skillExists = existingSkills.contains { skill in
                            (skill.value(forKey: "name") as? String) == officialSkill.name &&
                            (skill.value(forKey: "difficulty") as? String) == officialSkill.difficulty
                        }
                        
                        if !skillExists {
                            let skill = NSManagedObject(entity: skillEntity, insertInto: backgroundContext)
                            skill.setValue(UUID(), forKey: "id")
                            skill.setValue(officialSkill.name, forKey: "name")
                            skill.setValue(officialSkill.difficulty, forKey: "difficulty")
                            skill.setValue(officialSkill.isSequence, forKey: "isSequence")
                            skill.setValue(officialSkill.sequenceSkills, forKey: "sequenceSkills")
                            skill.setValue(sectionInContext, forKey: "section")
                            
                            skills.add(skill)
                            addedCount += 1
                        }
                    }
                    
                    try backgroundContext.save()
                    
                    DispatchQueue.main.async {
                        if addedCount == 0 {
                            self.errorMessage = "No new skills added - all Level \(level) skills already exist in this section"
                        } else {
                            self.errorMessage = nil // Clear any previous error
                        }
                        self.isLoading = false
                    }
                } catch {
                    DispatchQueue.main.async {
                        self.errorMessage = "Failed to add official skills: \(error.localizedDescription)"
                        self.isLoading = false
                    }
                }
            }
        }
    }
    
    func addAllOfficialSkills(to section: NSManagedObject, context: NSManagedObjectContext) {
        isLoading = true
        errorMessage = nil
        
        // Get all skills asynchronously to avoid blocking the UI
        OfficialSkillsData.shared.getAllSkills { [weak self] (allOfficialSkills: [OfficialSkill]) in
            guard let self = self else { return }
            let sectionID = section.objectID
            let backgroundContext = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
            backgroundContext.persistentStoreCoordinator = context.persistentStoreCoordinator
            
            backgroundContext.perform {
                do {
                    let sectionInContext = backgroundContext.object(with: sectionID)
                    
                    guard let skillEntity = NSEntityDescription.entity(forEntityName: "Skill", in: backgroundContext) else {
                        DispatchQueue.main.async {
                            self.errorMessage = "Failed to create Skill entity"
                            self.isLoading = false
                        }
                        return
                    }
                    
                    let skills = sectionInContext.mutableSetValue(forKey: "skills")
                    var addedCount = 0
                    
                    for officialSkill in allOfficialSkills {
                        // Check if skill already exists to avoid duplicates
                        let existingSkills = skills.allObjects as? [NSManagedObject] ?? []
                        let skillExists = existingSkills.contains { skill in
                            (skill.value(forKey: "name") as? String) == officialSkill.name &&
                            (skill.value(forKey: "difficulty") as? String) == officialSkill.difficulty
                        }
                        
                        if !skillExists {
                            let skill = NSManagedObject(entity: skillEntity, insertInto: backgroundContext)
                            skill.setValue(UUID(), forKey: "id")
                            skill.setValue(officialSkill.name, forKey: "name")
                            skill.setValue(officialSkill.difficulty, forKey: "difficulty")
                            skill.setValue(officialSkill.isSequence, forKey: "isSequence")
                            skill.setValue(officialSkill.sequenceSkills, forKey: "sequenceSkills")
                            skill.setValue(sectionInContext, forKey: "section")
                            
                            skills.add(skill)
                            addedCount += 1
                        }
                    }
                    
                    try backgroundContext.save()
                    
                    DispatchQueue.main.async {
                        if addedCount == 0 {
                            self.errorMessage = "No new skills added - all official skills already exist in this section"
                        } else {
                            self.errorMessage = nil // Clear any previous error
                        }
                        self.isLoading = false
                    }
                } catch {
                    DispatchQueue.main.async {
                        self.errorMessage = "Failed to add all official skills: \(error.localizedDescription)"
                        self.isLoading = false
                    }
                }
            }
        }
    }
    
    // MARK: - Skill Updates
    
    func updateSkill(_ skill: NSManagedObject, name: String, difficulty: String, isNameCustomized: Bool = false, context: NSManagedObjectContext) {
        // Basic validation
        if let validationError = validateNotEmpty(name, fieldName: "Skill name") {
            setError(validationError)
            return
        }
        
        Task {
            await performCoreDataOperationAndSave(
                operation: { context in
                    let skillInContext = context.object(with: skill.objectID)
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

                    skillInContext.setValue(officialSkill["name"], forKey: "name")
                    skillInContext.setValue(officialSkill["difficulty"], forKey: "difficulty")
                    skillInContext.setValue(officialSkill["isSequence"], forKey: "isSequence")
                    skillInContext.setValue(officialSkill["sequenceSkills"], forKey: "sequenceSkills")
                    
                    return true
                }
            )
        }
    }
    
    // MARK: - Helper Methods
    
    func getSequenceSkillCounts(for skill: NSManagedObject) -> [String: Int] {
        guard let isSequence = skill.value(forKey: "isSequence") as? Bool, isSequence,
              let sequenceSkills = skill.value(forKey: "sequenceSkills") as? String else { return [:] }
        return parseSequenceSkills(sequenceSkills)
    }
    
    /// Get the total number of skill instances (athletes assigned to skills)
    func getTotalSkillInstances(for skills: [Skill]) -> Int {
        // Initialize cache once to avoid repeated expensive lookups
        initializeCacheIfNeeded()
        
        // If cache is not ready yet, fall back to counting all athletes
        guard cacheInitialized else {
            return skills.reduce(0) { total, skill in
                return total + (skill.athletes?.count ?? 0)
            }
        }
        
        return skills.reduce(0) { total, skill in
            guard let skillName = skill.name else { return total }
            
            if stuntSkillCache.contains(skillName) || tossSkillCache.contains(skillName) {
                // For stunt and toss skills, count participants in the assigned stunt group
                if let stuntGroup = skill.stuntGroup {
                    var stuntGroupSize = 0
                    if stuntGroup.flyer != nil { stuntGroupSize += 1 }
                    if stuntGroup.spotter != nil { stuntGroupSize += 1 }
                    if stuntGroup.mainBase != nil { stuntGroupSize += 1 }
                    if stuntGroup.sideBase != nil { stuntGroupSize += 1 }
                    if stuntGroup.frontSpot != nil { stuntGroupSize += 1 }
                    return total + stuntGroupSize
                }
                return total
            } else {
                // For individual skills (tumbling, jumps), count assigned athletes
                return total + (skill.athletes?.count ?? 0)
            }
        }
    }
    
    /// Get the number of skill instances for a single skill
    func getSkillInstances(for skill: Skill) -> Int {
        guard let skillName = skill.name else { return 0 }
        
        // Initialize cache once to avoid repeated expensive lookups
        initializeCacheIfNeeded()
        
        // If cache is not ready yet, fall back to counting athletes
        guard cacheInitialized else {
            return skill.athletes?.count ?? 0
        }
        
        if stuntSkillCache.contains(skillName) || tossSkillCache.contains(skillName) {
            // For stunt and toss skills, count participants in the assigned stunt group
            if let stuntGroup = skill.stuntGroup {
                var stuntGroupSize = 0
                if stuntGroup.flyer != nil { stuntGroupSize += 1 }
                if stuntGroup.spotter != nil { stuntGroupSize += 1 }
                if stuntGroup.mainBase != nil { stuntGroupSize += 1 }
                if stuntGroup.sideBase != nil { stuntGroupSize += 1 }
                if stuntGroup.frontSpot != nil { stuntGroupSize += 1 }
                return stuntGroupSize
            }
            return 0
        } else {
            // For individual skills (tumbling, jumps), count assigned athletes
            return skill.athletes?.count ?? 0
        }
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
    
    func getOfficialSkillsForLevel(_ level: Int) -> [OfficialSkill] {
        return OfficialSkillsData.shared.getSkillsForLevel(level)
    }
    
    func getAllOfficialSkills(completion: @escaping ([OfficialSkill]) -> Void) {
        OfficialSkillsData.shared.getAllSkills(completion: completion)
    }
    
    func findOfficialSkill(name: String, difficulty: String, completion: @escaping (OfficialSkill?) -> Void) {
        OfficialSkillsData.shared.findOfficialSkill(name: name, difficulty: difficulty, completion: completion)
    }
    
    func getSkillLevel(name: String, difficulty: String, completion: @escaping (Int?) -> Void) {
        OfficialSkillsData.shared.getSkillLevel(name: name, difficulty: difficulty, completion: completion)
    }
    
    func getOfficialSkillsByCategory(_ category: String, completion: @escaping ([OfficialSkill]) -> Void) {
        OfficialSkillsData.shared.getAllSkills { allSkills in
            let filteredSkills = allSkills.filter { $0.category == category }
            completion(filteredSkills)
        }
    }
    
    func getOfficialSkillsByDifficulty(_ difficulty: String, completion: @escaping ([OfficialSkill]) -> Void) {
        OfficialSkillsData.shared.getAllSkills { allSkills in
            let filteredSkills = allSkills.filter { $0.difficulty == difficulty }
            completion(filteredSkills)
        }
    }
    
    // MARK: - Error Handling
    // Error handling is now provided by BaseViewModelImpl
}
