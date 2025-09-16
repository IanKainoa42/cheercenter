import CoreData
import Foundation
import SwiftUI

@MainActor
class SkillViewModel: ObservableObject {
    @Published var errorMessage: String?
    @Published var isLoading = false
    
    // Removed complex service dependencies for now to fix basic functionality
    
    let difficultyLevels = ["Level Appropriate", "Advanced Level Appropriate", "Elite Level Appropriate"]
    
    // Cached official stunt skill names for quick lookup
    private let stuntCategories: Set<String> = [
        "Stunts - Release Style",
        "Stunts - Inversion Style",
        "Stunts - Twisting",
        "Stunts - Combination/Other",
        "Stunts - Dismount"
    ]
    private lazy var stuntSkillNames: Set<String> = {
        // Simplified for now - return empty set to avoid dependency issues
        return Set<String>()
    }()
    
    private lazy var tossSkillNames: Set<String> = {
        // Simplified for now - return empty set to avoid dependency issues
        return Set<String>()
    }()
    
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
    
    func isStuntSkill(_ skillName: String) -> Bool {
        // Use the same logic as RoutineScoringEngine
        let allSkills = OfficialSkillsData.shared.getAllSkills()
        let stuntCategories = [
            "Stunts - Release Style", "Stunts - Inversion Style", "Stunts - Twisting",
            "Stunts - Combination/Other", "Stunts - Dismount"
        ]
        let stuntSkillNames = Set(allSkills
            .filter { stuntCategories.contains($0.category) }
            .map { $0.name.uppercased() })
        
        return stuntSkillNames.contains(skillName.uppercased())
    }
    
    func isTossSkill(_ skillName: String) -> Bool {
        // Use the same logic as RoutineScoringEngine
        let allSkills = OfficialSkillsData.shared.getAllSkills()
        let tossSkillNames = Set(allSkills
            .filter { $0.category == "Tosses" }
            .map { $0.name.uppercased() })
        
        return tossSkillNames.contains(skillName.uppercased())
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
    
    func addOfficialSkills(to section: NSManagedObject, level: Int) {
        // Note: This would need to be implemented with the OfficialSkillsData
        // For now, we'll create a placeholder implementation
        errorMessage = "Official skills integration needs to be completed"
    }
    
    func addAllOfficialSkills(to section: NSManagedObject) {
        // Note: This would need to be implemented with the OfficialSkillsData
        // For now, we'll create a placeholder implementation
        errorMessage = "Official skills integration needs to be completed"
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
    
    // MARK: - Error Handling
    
    func clearError() {
        errorMessage = nil
    }
}
