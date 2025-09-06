import Foundation
import CoreData

class SkillViewModel: ObservableObject {
    @Published var showingAddSkill = false
    @Published var newSkillName = ""
    @Published var newSkillDifficulty = "Beginner"
    
    private let context = PersistenceController.shared.container.viewContext
    
    let difficultyLevels = ["Beginner", "Intermediate", "Advanced", "Elite"]
    
    func addSkill(to section: Section, name: String, difficulty: String) {
        guard !name.isEmpty else { return }
        
        let skill = Skill(context: context)
        skill.id = UUID()
        skill.name = name
        skill.difficulty = difficulty
        skill.section = section
        
        do {
            try context.save()
        } catch {
            print("Failed to save context: \(error)")
        }
        
        newSkillName = ""
        newSkillDifficulty = "Beginner"
        showingAddSkill = false
    }
    
    func deleteSkill(_ skill: Skill) {
        context.delete(skill)
        do {
            try context.save()
        } catch {
            print("Failed to save context: \(error)")
        }
    }
    
    func assignAthlete(_ athlete: Athlete, to skill: Skill) {
        // Create a new skill instance for this athlete
        let newSkill = Skill(context: context)
        newSkill.id = UUID()
        newSkill.name = skill.name
        newSkill.difficulty = skill.difficulty
        newSkill.section = skill.section
        newSkill.addToAthletes(athlete)
        
        do {
            try context.save()
        } catch {
            print("Failed to save context: \(error)")
        }
    }
    
    func unassignAthlete(_ athlete: Athlete, from skill: Skill) {
        // Find and delete the specific skill instance for this athlete
        if let athletes = skill.athletes as? Set<Athlete>, athletes.contains(athlete) {
            context.delete(skill)
            
            do {
                try context.save()
            } catch {
                print("Failed to save context: \(error)")
            }
        }
    }
    
    func isAthleteAssigned(_ athlete: Athlete, to skill: Skill) -> Bool {
        // Check if there's already a skill instance for this athlete with the same name and section
        let request: NSFetchRequest<Skill> = Skill.fetchRequest()
        request.predicate = NSPredicate(format: "name == %@ AND section == %@ AND ANY athletes == %@", 
                                      skill.name ?? "", skill.section!, athlete)
        
        do {
            let existingSkills = try context.fetch(request)
            return !existingSkills.isEmpty
        } catch {
            print("Failed to fetch skills: \(error)")
            return false
        }
    }
    
    func getSkillInstance(for athlete: Athlete, skillTemplate: Skill) -> Skill? {
        let request: NSFetchRequest<Skill> = Skill.fetchRequest()
        request.predicate = NSPredicate(format: "name == %@ AND section == %@ AND ANY athletes == %@", 
                                      skillTemplate.name ?? "", skillTemplate.section!, athlete)
        
        do {
            let existingSkills = try context.fetch(request)
            return existingSkills.first
        } catch {
            print("Failed to fetch skill instance: \(error)")
            return nil
        }
    }
    
    func addSampleSkills(to section: Section) {
        let sampleSkills = [
            ("Back Handspring", "Intermediate"),
            ("Roundoff Back Handspring", "Advanced"),
            ("Standing Tuck", "Advanced"),
            ("Running Tuck", "Intermediate"),
            ("Layout", "Elite"),
            ("Full Twist", "Elite"),
            ("Toe Touch", "Beginner"),
            ("Pike Jump", "Beginner"),
            ("Hurdler", "Intermediate"),
            ("Scorpion", "Advanced")
        ]
        
        for (name, difficulty) in sampleSkills {
            let skill = Skill(context: context)
            skill.id = UUID()
            skill.name = name
            skill.difficulty = difficulty
            skill.section = section
        }
        
        do {
            try context.save()
        } catch {
            print("Failed to save sample skills: \(error)")
        }
    }
}
