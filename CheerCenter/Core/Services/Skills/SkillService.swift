import CoreData
import Foundation

/// Concrete implementation of SkillServiceProtocol
/// Provides skill management functionality with proper error handling and Core Data integration
final class SkillService: SkillServiceProtocol {
    let context: NSManagedObjectContext
    
    init(context: NSManagedObjectContext) {
        self.context = context
    }
    
    // MARK: - DataServiceProtocol Implementation
    
    func save() throws {
        guard context.hasChanges else { return }
        try context.save()
    }
    
    func rollback() {
        context.rollback()
    }
    
    func refresh<T: NSManagedObject>(_ object: T) {
        context.refresh(object, mergeChanges: false)
    }
    
    // MARK: - SkillServiceProtocol Implementation
    
    func createSkill(name: String, difficulty: String, sectionName: String?) throws -> Skill {
        let skill = Skill(context: context)
        skill.id = UUID()
        skill.name = name
        skill.difficulty = difficulty
        skill.sectionName = sectionName
        skill.sectionOrder = 1 // Set required field
        skill.isSequence = false
        skill.isSpecialized = false
        
        try save()
        return skill
    }
    
    func fetchSkills(for routine: Routine?) throws -> [Skill] {
        let request: NSFetchRequest<Skill> = Skill.fetchRequest()
        
        if let routine = routine {
            request.predicate = NSPredicate(format: "routine == %@", routine)
        }
        
        request.sortDescriptors = [
            NSSortDescriptor(keyPath: \Skill.sectionName, ascending: true),
            NSSortDescriptor(keyPath: \Skill.sectionOrder, ascending: true),
        ]
        
        return try context.fetch(request)
    }
    
    func updateSkill(_ skill: Skill, name: String?, difficulty: String?, sectionName: String?) throws {
        if let name = name {
            skill.name = name
        }
        if let difficulty = difficulty {
            skill.difficulty = difficulty
        }
        if let sectionName = sectionName {
            skill.sectionName = sectionName
        }
        
        try save()
    }
    
    func deleteSkill(_ skill: Skill) throws {
        context.delete(skill)
        try save()
    }
    
    func assignSkill(_ skill: Skill, to athlete: Athlete) throws {
        skill.addToAthletes(athlete)
        try save()
    }
    
    func unassignSkill(_ skill: Skill, from athlete: Athlete) throws {
        skill.removeFromAthletes(athlete)
        try save()
    }
}
