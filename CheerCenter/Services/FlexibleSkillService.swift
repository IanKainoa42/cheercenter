import Foundation
import CoreData
import SwiftUI

/// Service to manage skills with section metadata instead of Section entities
class FlexibleSkillService {
    private let context: NSManagedObjectContext
    
    init(context: NSManagedObjectContext = PersistenceController.shared.container.viewContext) {
        self.context = context
    }
    
    /// Add a skill to a routine with section metadata
    func addSkill(to routine: Routine, name: String, difficulty: String, sectionName: String, isSequence: Bool = false, sequenceSkills: String? = nil) -> Skill? {
        let skill = Skill(context: context)
        skill.id = UUID()
        skill.name = name
        skill.difficulty = difficulty
        skill.isSequence = isSequence
        skill.sectionName = sectionName
        skill.sectionType = determineSectionType(from: sectionName)
        skill.isSpecialized = sectionName.lowercased().contains("jump")
        skill.routine = routine
        
        // Set section order
        skill.sectionOrder = getNextOrder(for: sectionName, in: routine)
        
        if let sequenceSkills = sequenceSkills {
            skill.sequenceSkills = sequenceSkills
        }
        
        do {
            try context.save()
            return skill
        } catch {
            print("❌ Failed to add skill: \(error)")
            return nil
        }
    }
    
    /// Move a skill to a different section
    func moveSkill(_ skill: Skill, toSection sectionName: String) {
        skill.sectionName = sectionName
        skill.sectionType = determineSectionType(from: sectionName)
        skill.isSpecialized = sectionName.lowercased().contains("jump")
        skill.sectionOrder = getNextOrder(for: sectionName, in: skill.routine!)
        
        do {
            try context.save()
        } catch {
            print("❌ Failed to move skill: \(error)")
        }
    }
    
    /// Reorder sections by updating sectionOrder values
    func reorderSections(in routine: Routine, newOrder: [String]) {
        guard let skills = routine.skills as? Set<Skill> else { return }
        
        for (index, sectionName) in newOrder.enumerated() {
            let sectionSkills = skills.filter { $0.sectionName == sectionName }
            for skill in sectionSkills {
                skill.sectionOrder = Int16(index)
            }
        }
        
        do {
            try context.save()
        } catch {
            print("❌ Failed to reorder sections: \(error)")
        }
    }
    
    /// Get all unique section names for a routine
    func getSectionNames(for routine: Routine) -> [String] {
        guard let skills = routine.skills as? Set<Skill> else { return [] }
        
        let sectionNames = skills.compactMap { $0.sectionName }
        return Array(Set(sectionNames)).sorted { first, second in
            let order1 = skills.first { $0.sectionName == first }?.sectionOrder ?? 0
            let order2 = skills.first { $0.sectionName == second }?.sectionOrder ?? 0
            return order1 < order2
        }
    }
    
    /// Get skills for a specific section
    func getSkills(for sectionName: String, in routine: Routine) -> [Skill] {
        guard let skills = routine.skills as? Set<Skill> else { return [] }
        
        return skills
            .filter { $0.sectionName == sectionName }
            .sorted { ($0.sectionOrder, $0.name ?? "") < ($1.sectionOrder, $1.name ?? "") }
    }
    
    /// Create a new section by adding a skill with that section name
    func createSection(named sectionName: String, in routine: Routine) {
        // Sections are created implicitly when skills are added
        // This method exists for API compatibility
        print("📝 Section '\(sectionName)' will be created when first skill is added")
    }
    
    /// Delete a section by removing all skills in that section
    func deleteSection(named sectionName: String, in routine: Routine) {
        guard let skills = routine.skills as? Set<Skill> else { return }
        
        let sectionSkills = skills.filter { $0.sectionName == sectionName }
        
        for skill in sectionSkills {
            context.delete(skill)
        }
        
        do {
            try context.save()
        } catch {
            print("❌ Failed to delete section: \(error)")
        }
    }
    
    /// Get the next order value for a section
    private func getNextOrder(for sectionName: String, in routine: Routine) -> Int16 {
        guard let skills = routine.skills as? Set<Skill> else { return 0 }
        
        let sectionSkills = skills.filter { $0.sectionName == sectionName }
        let maxOrder = sectionSkills.map { $0.sectionOrder }.max() ?? -1
        return maxOrder + 1
    }
    
    /// Determine section type from section name
    private func determineSectionType(from sectionName: String) -> String {
        let name = sectionName.lowercased()
        
        if name.contains("opening") {
            return "opening"
        } else if name.contains("standing tumbling 1") || name.contains("standing tumbling") {
            return "standingTumbling1"
        } else if name.contains("standing tumbling 2") {
            return "standingTumbling2"
        } else if name.contains("running tumbling 1") || name.contains("running tumbling") {
            return "runningTumbling1"
        } else if name.contains("running tumbling 2") {
            return "runningTumbling2"
        } else if name.contains("toss") {
            return "tosses"
        } else if name.contains("jump") {
            return "jumps"
        } else if name.contains("stunt") && name.contains("max") {
            return "maxStunt"
        } else if name.contains("stunt") {
            return "stunts"
        } else if name.contains("pyramid 1") || name.contains("pyramid") {
            return "pyramid1"
        } else if name.contains("pyramid 2") {
            return "pyramid2"
        } else if name.contains("dance") {
            return "dance"
        } else {
            return "custom"
        }
    }
    
    /// Get common section names for new routines
    static let commonSections = [
        "Opening", "Standing Tumbling 1", "Standing Tumbling 2", 
        "Running Tumbling 1", "Running Tumbling 2", "Tosses", 
        "Jumps", "Stunts", "Max Stunt", "Pyramid 1", "Pyramid 2", "Dance"
    ]
}
