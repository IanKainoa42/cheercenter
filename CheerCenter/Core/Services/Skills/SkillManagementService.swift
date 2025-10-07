import Foundation
import CoreData
import SwiftUI

/// Statistics for a routine section
struct SectionStats {
    let skillCount: Int
    let assignedSkills: Int
    let totalAthletes: Int
    let sectionOrder: Int16
    
    var isComplete: Bool {
        return assignedSkills == skillCount && skillCount > 0
    }
    
    var assignmentPercentage: Double {
        guard skillCount > 0 else { return 0 }
        return Double(assignedSkills) / Double(skillCount)
    }
}

/// Service for comprehensive skill management including assignment, organization, and tracking.
/// Handles skill creation, section management, athlete assignments, and performance tracking
/// with flexible section-based organization instead of rigid Section entities.
class SkillManagementService: BaseCoreDataService {
    override init(context: NSManagedObjectContext = PersistenceController.shared.container.viewContext, backgroundContextPool: BackgroundContextPool? = nil) {
        super.init(context: context, backgroundContextPool: backgroundContextPool)
    }
    
    /// Add a skill to a routine with section metadata
    func addSkill(to routine: Routine, name: String, difficulty: String, sectionName: String, sectionNumber: Int16, isSequence: Bool = false, sequenceSkills: String? = nil, attemptCount: Int = 1, categoryName: String? = nil) -> Skill? {
        do {
            let skill = try createEntity(entityName: "Skill") { skill in
                guard let skill = skill as? Skill else { return }
                
                // Use typed property access for better type safety
                skill.id = UUID()
                skill.name = name
                skill.difficulty = difficulty
                skill.isSequence = isSequence
                skill.sectionName = sectionName
                skill.sectionType = determineSectionType(from: sectionName)
                skill.isSpecialized = sectionName.lowercased().contains("jump")
                skill.routine = routine
                skill.sectionOrder = sectionNumber  // Use the provided section number
                skill.attemptCount = Int16(attemptCount)
                
                if let sequenceSkills = sequenceSkills {
                    skill.sequenceSkills = sequenceSkills
                }
                
                // Assign category if provided
                if let categoryName = categoryName {
                    let request: NSFetchRequest<NSManagedObject> = NSFetchRequest(entityName: "Category")
                    request.predicate = NSPredicate(format: "name == %@", categoryName)
                    if let category = try? context.fetch(request).first {
                        skill.setValue(category, forKey: "category")
                    }
                }
            }
            
            try saveContext()
            return skill as? Skill
        } catch {
            setError("Failed to add skill: \(error.localizedDescription)")
            return nil
        }
    }
    
    /// Move a skill to a different section
    func moveSkill(_ skill: Skill, toSection sectionName: String) {
        do {
            try updateEntity(skill) { skill in
                skill.sectionName = sectionName
                skill.sectionType = determineSectionType(from: sectionName)
                skill.isSpecialized = sectionName.lowercased().contains("jump")
                skill.sectionOrder = getNextOrder(for: sectionName, in: skill.routine!)
            }
        } catch {
            setError("Failed to move skill: \(error.localizedDescription)")
        }
    }
    
    /// Move a skill to a different numbered section
    func moveSkill(_ skill: Skill, toSectionNumber sectionNumber: Int16) {
        do {
            try updateEntity(skill) { skill in
                skill.sectionOrder = sectionNumber
            }
        } catch {
            setError("Failed to move skill: \(error.localizedDescription)")
        }
    }
    
    /// Reorder sections by updating sectionOrder values
    func reorderSections(in routine: Routine, newOrder: [String]) {
        guard let skills = routine.skills as? Set<Skill> else { return }
        
        do {
            for (index, sectionName) in newOrder.enumerated() {
                let sectionSkills = skills.filter { skill in
            (CoreDataSafetyUtils.safeAccessRelationship { skill.sectionName } ?? nil) == sectionName
        }
                for skill in sectionSkills {
                    try updateEntity(skill) { skill in
                        skill.sectionOrder = Int16(index)
                    }
                }
            }
        } catch {
            setError("Failed to reorder sections: \(error.localizedDescription)")
        }
    }
    
    /// Get all unique section names for a routine
    func getSectionNames(for routine: Routine) -> [String] {
        guard let skills = routine.skills as? Set<Skill> else { return [] }
        
        let sectionNames = skills.compactMap { skill in
            CoreDataSafetyUtils.safeAccessRelationship { skill.sectionName } ?? nil
        }
        return Array(Set(sectionNames)).sorted { first, second in
            let order1 = skills.first { skill in
                (CoreDataSafetyUtils.safeAccessRelationship { skill.sectionName } ?? nil) == first
            }?.sectionOrder ?? 0
            let order2 = skills.first { skill in
                (CoreDataSafetyUtils.safeAccessRelationship { skill.sectionName } ?? nil) == second
            }?.sectionOrder ?? 0
            return order1 < order2
        }
    }
    
    /// Get skills for a specific section
    func getSkills(for sectionName: String, in routine: Routine) -> [Skill] {
        guard let skills = routine.skills as? Set<Skill> else { return [] }
        
        return skills
            .filter { skill in
                (CoreDataSafetyUtils.safeAccessRelationship { skill.sectionName } ?? nil) == sectionName
            }
            .sorted { lhs, rhs in
                let lhsName = (CoreDataSafetyUtils.safeAccessRelationship { lhs.name } ?? nil) ?? ""
                let rhsName = (CoreDataSafetyUtils.safeAccessRelationship { rhs.name } ?? nil) ?? ""
                return (lhs.sectionOrder, lhsName) < (rhs.sectionOrder, rhsName)
            }
    }
    
    /// Create a new section by adding a skill with that section name
    func createSection(named sectionName: String, in routine: Routine) {
        // Sections are created implicitly when skills are added
        // This method exists for API compatibility
        // Section '\(sectionName)' will be created when first skill is added
    }
    
    /// Rename a section by updating all skills in that section
    func renameSection(from oldName: String, to newName: String, in routine: Routine) {
        guard let skills = routine.skills as? Set<Skill> else { return }
        
        let sectionSkills = skills.filter { skill in
            (CoreDataSafetyUtils.safeAccessRelationship { skill.sectionName } ?? nil) == oldName
        }
        
        do {
            for skill in sectionSkills {
                try updateEntity(skill) { skill in
                    skill.sectionName = newName
                    skill.sectionType = determineSectionType(from: newName)
                    skill.isSpecialized = newName.lowercased().contains("jump")
                }
            }
        } catch {
            setError("Failed to rename section: \(error.localizedDescription)")
        }
    }
    
    /// Get section statistics for a routine
    func getSectionStatistics(for routine: Routine) -> [String: SectionStats] {
        guard let skills = routine.skills as? Set<Skill> else { return [:] }
        
        let groupedSkills = Dictionary(grouping: skills) { skill in
            (CoreDataSafetyUtils.safeAccessRelationship { skill.sectionName } ?? nil) ?? "Unassigned"
        }
        
        var stats: [String: SectionStats] = [:]
        
        for (sectionName, sectionSkills) in groupedSkills {
            let assignedSkills = sectionSkills.filter { !($0.athletes?.allObjects.isEmpty ?? true) }
            let totalAthletes = sectionSkills.compactMap { $0.athletes?.count }.reduce(0, +)
            
            stats[sectionName] = SectionStats(
                skillCount: sectionSkills.count,
                assignedSkills: assignedSkills.count,
                totalAthletes: totalAthletes,
                sectionOrder: sectionSkills.first?.sectionOrder ?? 0
            )
        }
        
        return stats
    }
    
    /// Check if a section name is available (not already used)
    func isSectionNameAvailable(_ name: String, in routine: Routine) -> Bool {
        guard let skills = routine.skills as? Set<Skill> else { return true }
        
        let existingNames = skills.compactMap { skill in
            CoreDataSafetyUtils.safeAccessRelationship { skill.sectionName } ?? nil
        }
        return !existingNames.contains(name)
    }
    
    /// Get the next available section order
    func getNextSectionOrder(for routine: Routine) -> Int16 {
        guard let skills = routine.skills as? Set<Skill> else { return 0 }
        
        let maxOrder = skills.map { $0.sectionOrder }.max() ?? -1
        return maxOrder + 1
    }
    
    /// Delete a section by removing all skills in that section
    func deleteSection(named sectionName: String, in routine: Routine) {
        guard let skills = routine.skills as? Set<Skill> else { return }
        
        let sectionSkills = skills.filter { skill in
            (CoreDataSafetyUtils.safeAccessRelationship { skill.sectionName } ?? nil) == sectionName
        }
        
        do {
            for skill in sectionSkills {
                try deleteEntity(skill)
            }
        } catch {
            setError("Failed to delete section: \(error.localizedDescription)")
        }
    }
    
    /// Get the next order value for a section
    private func getNextOrder(for sectionName: String, in routine: Routine) -> Int16 {
        guard let skills = routine.skills as? Set<Skill> else { return 0 }
        
        let sectionSkills = skills.filter { skill in
            (CoreDataSafetyUtils.safeAccessRelationship { skill.sectionName } ?? nil) == sectionName
        }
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
