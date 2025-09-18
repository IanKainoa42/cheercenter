import CoreData
import Foundation
import SwiftUI

@MainActor
class SkillViewModel: ObservableObject {
    @Published var errorMessage: String?
    @Published var isLoading = false
    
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
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = "Skill name cannot be empty"
            return
        }
        
        isLoading = true
        errorMessage = nil

        defer { isLoading = false }

        do {
            let sectionInContext = context.object(with: section.objectID)

            guard let skillEntity = NSEntityDescription.entity(forEntityName: "Skill", in: context) else {
                throw NSError(domain: "SkillCreation", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to create Skill entity"])
            }

            let skill = NSManagedObject(entity: skillEntity, insertInto: context)
            skill.setValue(UUID(), forKey: "id")
            skill.setValue(name, forKey: "name")
            skill.setValue(difficulty, forKey: "difficulty")
            skill.setValue(sectionInContext, forKey: "section")

            let skills = sectionInContext.mutableSetValue(forKey: "skills")
            skills.add(skill)

            try context.save()
        } catch {
            errorMessage = "Failed to save skill: \(error.localizedDescription)"
        }
    }
    
    func addSkillSequence(to section: NSManagedObject, name: String, difficulty: String, sequenceSkills: String, context: NSManagedObjectContext) {
        // Basic validation
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = "Skill name cannot be empty"
            return
        }
        
        guard !sequenceSkills.isEmpty else {
            errorMessage = "Sequence skills cannot be empty"
            return
        }
        
        isLoading = true
        errorMessage = nil

        defer { isLoading = false }

        do {
            let sectionInContext = context.object(with: section.objectID)

            guard let skillEntity = NSEntityDescription.entity(forEntityName: "Skill", in: context) else {
                throw NSError(domain: "SkillCreation", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to create Skill entity"])
            }

            let skill = NSManagedObject(entity: skillEntity, insertInto: context)
            skill.setValue(UUID(), forKey: "id")
            skill.setValue(name, forKey: "name")
            skill.setValue(difficulty, forKey: "difficulty")
            skill.setValue(true, forKey: "isSequence")
            skill.setValue(sequenceSkills, forKey: "sequenceSkills")
            skill.setValue(sectionInContext, forKey: "section")

            let skills = sectionInContext.mutableSetValue(forKey: "skills")
            skills.add(skill)

            try context.save()
        } catch {
            errorMessage = "Failed to save skill sequence: \(error.localizedDescription)"
        }
    }
    
    func deleteSkill(_ skill: NSManagedObject, context: NSManagedObjectContext) {
        isLoading = true
        errorMessage = nil

        defer { isLoading = false }

        do {
            context.delete(skill)
            try context.save()
        } catch {
            errorMessage = "Failed to delete skill: \(error.localizedDescription)"
        }
    }
    
    // MARK: - Athlete Assignment
    
    func assignAthlete(_ athlete: NSManagedObject, to skill: NSManagedObject, context: NSManagedObjectContext) {
        do {
            let athletes = skill.mutableSetValue(forKey: "athletes")
            athletes.add(athlete)
            try context.save()
        } catch {
            errorMessage = "Failed to assign athlete to skill: \(error.localizedDescription)"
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
        do {
            let athletes = skill.mutableSetValue(forKey: "athletes")
            athletes.remove(athlete)
            try context.save()
        } catch {
            errorMessage = "Failed to unassign athlete from skill: \(error.localizedDescription)"
        }
    }
    
    func isAthleteAssigned(_ athlete: NSManagedObject, to skill: NSManagedObject) -> Bool {
        guard let athletes = skill.value(forKey: "athletes") as? NSSet else { return false }
        return athletes.contains(athlete)
    }
    
    // MARK: - Stunt Group Assignment
    
    func assignStuntGroup(_ stuntGroup: NSManagedObject, to skill: NSManagedObject, context: NSManagedObjectContext) {
        do {
            skill.setValue(stuntGroup, forKey: "stuntGroup")
            try context.save()
        } catch {
            errorMessage = "Failed to assign stunt group to skill: \(error.localizedDescription)"
        }
    }

    func unassignStuntGroup(_ stuntGroup: NSManagedObject, from skill: NSManagedObject, context: NSManagedObjectContext) {
        do {
            if let currentStuntGroup = skill.value(forKey: "stuntGroup") as? NSManagedObject,
               currentStuntGroup == stuntGroup {
                skill.setValue(nil, forKey: "stuntGroup")
            }
            try context.save()
        } catch {
            errorMessage = "Failed to unassign stunt group from skill: \(error.localizedDescription)"
        }
    }
    
    func isStuntGroupAssigned(_ stuntGroup: NSManagedObject, to skill: NSManagedObject) -> Bool {
        guard let currentStuntGroup = skill.value(forKey: "stuntGroup") as? NSManagedObject else { return false }
        return currentStuntGroup == stuntGroup
    }
    
    // MARK: - Bulk Assignment
    
    func bulkAssignStuntGroups(_ stuntGroups: [NSManagedObject], to skills: [NSManagedObject], context: NSManagedObjectContext) {
        do {
            for skill in skills {
                if let firstGroup = stuntGroups.first {
                    skill.setValue(firstGroup, forKey: "stuntGroup")
                }
            }
            try context.save()
        } catch {
            errorMessage = "Failed to bulk assign stunt groups: \(error.localizedDescription)"
        }
    }

    func bulkAssignAthletes(_ athletes: [NSManagedObject], to skills: [NSManagedObject], context: NSManagedObjectContext) {
        do {
            for skill in skills {
                let skillAthletes = skill.mutableSetValue(forKey: "athletes")
                for athlete in athletes {
                    skillAthletes.add(athlete)
                }
            }
            try context.save()
        } catch {
            errorMessage = "Failed to bulk assign athletes: \(error.localizedDescription)"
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
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = "Skill name cannot be empty"
            return
        }
        
        isLoading = true
        errorMessage = nil

        defer { isLoading = false }

        do {
            let skillInContext = context.object(with: skill.objectID)
            skillInContext.setValue(difficulty, forKey: "difficulty")

            if isNameCustomized {
                skillInContext.setValue(name, forKey: "name")
            } else {
                skillInContext.setValue(getDefaultNameForDifficulty(difficulty), forKey: "name")
            }

            try context.save()
        } catch {
            errorMessage = "Failed to update skill: \(error.localizedDescription)"
        }
    }
    
    func replaceSkill(_ skill: NSManagedObject, with officialSkill: [String: Any], context: NSManagedObjectContext) {
        isLoading = true
        errorMessage = nil

        defer { isLoading = false }

        do {
            let skillInContext = context.object(with: skill.objectID)

            skillInContext.setValue(officialSkill["name"], forKey: "name")
            skillInContext.setValue(officialSkill["difficulty"], forKey: "difficulty")
            skillInContext.setValue(officialSkill["isSequence"], forKey: "isSequence")
            skillInContext.setValue(officialSkill["sequenceSkills"], forKey: "sequenceSkills")

            try context.save()
        } catch {
            errorMessage = "Failed to replace skill: \(error.localizedDescription)"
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
    
    func getAllOfficialSkills() -> [OfficialSkill] {
        return OfficialSkillsData.shared.getAllSkills()
    }
    
    func findOfficialSkill(name: String, difficulty: String) -> OfficialSkill? {
        return OfficialSkillsData.shared.findOfficialSkill(name: name, difficulty: difficulty)
    }
    
    func getSkillLevel(name: String, difficulty: String) -> Int? {
        return OfficialSkillsData.shared.getSkillLevel(name: name, difficulty: difficulty)
    }
    
    func getOfficialSkillsByCategory(_ category: String) -> [OfficialSkill] {
        let allSkills = OfficialSkillsData.shared.getAllSkills()
        return allSkills.filter { $0.category == category }
    }
    
    func getOfficialSkillsByDifficulty(_ difficulty: String) -> [OfficialSkill] {
        let allSkills = OfficialSkillsData.shared.getAllSkills()
        return allSkills.filter { $0.difficulty == difficulty }
    }
    
    // MARK: - Error Handling
    
    func clearError() {
        errorMessage = nil
    }
}
