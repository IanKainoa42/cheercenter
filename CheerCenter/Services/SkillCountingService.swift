import Foundation
import CoreData
import SwiftUI

/// Service for counting skill instances by category and difficulty level
/// 
/// Skill instances represent the actual contributing elements:
/// - For individual skills (tumbling, jumps): 1 athlete = 1 skill instance
/// - For group skills (stunts, tosses): 1 stunt group = 1 skill instance
/// - For multi-attempt skills: each attempt counts as a separate skill instance
class SkillCountingService: ObservableObject {
    
    // MARK: - Core Data Context
    let context: NSManagedObjectContext
    
    // MARK: - Singleton
    static let shared = SkillCountingService()
    
    private init() {
        self.context = PersistenceController.shared.container.viewContext
    }
    
    // MARK: - Public Methods
    
    /// Get skill instance counts for a team's routine by category and difficulty level
    func getSkillCountsForTeam(_ team: NSManagedObject) -> [CategorySkillCount] {
        // Use a direct fetch approach instead of object conversion
        let teamID = team.objectID
        
        // Fetch skills directly using the team's objectID
        let request = NSFetchRequest<NSManagedObject>(entityName: "Skill")
        request.predicate = NSPredicate(format: "routine.team == %@", teamID)
        
        do {
            let skills = try context.fetch(request)
            // Add safety check for empty or invalid skills
            guard !skills.isEmpty else { return [] }
            return processSkills(skills)
        } catch {
            print("Error fetching skills for team: \(error)")
            return []
        }
    }
    
    /// Get skill instance counts for a routine by category and difficulty level
    func getSkillCountsForRoutine(_ routine: NSManagedObject) -> [CategorySkillCount] {
        // Use a direct fetch approach instead of object conversion
        let routineID = routine.objectID
        
        // Fetch skills directly using the routine's objectID
        let request = NSFetchRequest<NSManagedObject>(entityName: "Skill")
        request.predicate = NSPredicate(format: "routine == %@", routineID)
        
        do {
            let skills = try context.fetch(request)
            return processSkills(skills)
        } catch {
            print("Error fetching skills for routine: \(error)")
            return []
        }
    }
    
    /// Get total skill instance count for a category across all difficulty levels
    func getTotalSkillCount(for categoryName: String, in routine: NSManagedObject) -> Int {
        // Use a direct fetch approach
        let routineID = routine.objectID
        
        let request = NSFetchRequest<NSManagedObject>(entityName: "Skill")
        request.predicate = NSPredicate(format: "routine == %@ AND category.name == %@", routineID, categoryName)
        
        do {
            let skills = try context.fetch(request)
            return skills.reduce(0) { total, skill in
                return total + countSkillInstances(skill)
            }
        } catch {
            print("Error fetching skills for category: \(error)")
            return 0
        }
    }
    
    // MARK: - Private Methods
    
    /// Process skills and return category counts
    private func processSkills(_ skills: [NSManagedObject]) -> [CategorySkillCount] {
        // Group skills by category
        var categoryCounts: [String: CategorySkillCount] = [:]
        
        for skill in skills {
            // Handle both NSManagedObject category and String category
            let categoryName: String
            if let category = skill.value(forKey: "category") as? NSManagedObject,
               let name = category.value(forKey: "name") as? String {
                categoryName = name
            } else if let name = skill.value(forKey: "category") as? String {
                categoryName = name
            } else {
                continue
            }
            
            guard let difficulty = skill.value(forKey: "difficulty") as? String else { continue }
            
            // Initialize category if not exists
            if categoryCounts[categoryName] == nil {
                categoryCounts[categoryName] = CategorySkillCount(
                    categoryName: categoryName,
                    levelAppropriate: 0,
                    advanced: 0,
                    elite: 0
                )
            }
            
            // Count skill instances based on skill type
            let skillInstances = countSkillInstances(skill)
            
            // Add to appropriate difficulty level
            switch difficulty {
            case "Level Appropriate":
                categoryCounts[categoryName]?.levelAppropriate += skillInstances
            case "Advanced":
                categoryCounts[categoryName]?.advanced += skillInstances
            case "Elite":
                categoryCounts[categoryName]?.elite += skillInstances
            default:
                break
            }
        }
        
        // Convert to array and sort by display order
        let categoryService = CategoryService.shared
        let allCategories = categoryService.getAllCategories()
        
        return categoryCounts.values.sorted { category1, category2 in
            let order1 = allCategories.first { ($0.value(forKey: "name") as? String) == category1.categoryName }?.value(forKey: "displayOrder") as? Int16 ?? 999
            let order2 = allCategories.first { ($0.value(forKey: "name") as? String) == category2.categoryName }?.value(forKey: "displayOrder") as? Int16 ?? 999
            return order1 < order2
        }
    }
    
    /// Count skill instances based on skill type and counting logic
    private func countSkillInstances(_ skill: NSManagedObject) -> Int {
        // Safely access skill properties with error handling
        guard let skillName = skill.value(forKey: "name") as? String else { return 0 }
        let sectionName = (skill.value(forKey: "sectionName") as? String ?? "").lowercased()
        
        // Add safety check for skill object validity
        guard !skillName.isEmpty else { return 0 }
        
        // Determine if this is a group skill or individual skill
        if isGroupSkill(skillName: skillName, sectionName: sectionName) {
            // Group skills: count stunt groups (1 group = 1 skill instance)
            if let stuntGroups = skill.value(forKey: "stuntGroups") as? Set<NSManagedObject>, !stuntGroups.isEmpty {
                return stuntGroups.count
            }
            return 0
        } else {
            // Individual skills: count athletes (1 athlete = 1 skill instance)
            if let athletes = skill.value(forKey: "athletes") as? Set<NSManagedObject> {
                return athletes.count
            }
            return 0
        }
    }
    
    /// Determine if a skill is a group skill based on name and section
    private func isGroupSkill(skillName: String, sectionName: String) -> Bool {
        // Stunt skills are group skills
        if isStuntSkill(skillName) {
            return true
        }
        
        // Toss skills are group skills
        if isTossSkill(skillName) {
            return true
        }
        
        // Pyramid skills are group skills
        if sectionName.contains("pyramid") {
            return true
        }
        
        // Tumbling and jump skills are individual skills
        return false
    }
    
    /// Check if a skill is a stunt skill
    private func isStuntSkill(_ skillName: String) -> Bool {
        let stuntKeywords = ["stunt", "liberty", "extension", "cupie", "scale", "arabesque", "scorpion", "bow", "helicopter", "rewind", "tick-tock", "switch", "full-up", "full-around", "half-up", "half-around"]
        return stuntKeywords.contains { skillName.lowercased().contains($0) }
    }
    
    /// Check if a skill is a toss skill
    private func isTossSkill(_ skillName: String) -> Bool {
        let tossKeywords = ["toss", "basket", "dismount", "cradle", "pop", "whip", "twist", "tuck", "pike", "layout"]
        return tossKeywords.contains { skillName.lowercased().contains($0) }
    }
}

