import CoreData

class SkillViewModel: ObservableObject {
    @Published var showingAddSkill = false
    @Published var newSkillName = ""
    @Published var newSkillDifficulty = "Level Appropriate"
    
    private let context = PersistenceController.shared.container.viewContext
    
    let difficultyLevels = ["Level Appropriate", "Advanced Level Appropriate", "Elite Level Appropriate"]
    
    func addSkill(to section: Section, name: String, difficulty: String) {
        guard !name.isEmpty else { return }
        
        let backgroundContext = PersistenceController.shared.container.newBackgroundContext()
        backgroundContext.perform {
            let skill = Skill(context: backgroundContext)
            skill.id = UUID()
            skill.name = name
            skill.difficulty = difficulty
            skill.isSequence = false
            skill.section = backgroundContext.object(with: section.objectID) as? Section
            
            do {
                try backgroundContext.save()
                DispatchQueue.main.async {
                    self.newSkillName = ""
                    self.newSkillDifficulty = "Level Appropriate"
                    self.showingAddSkill = false
                }
            } catch {
                print("Failed to save context: \(error)")
            }
        }
    }
    
    func addSkillSequence(to section: Section, name: String, difficulty: String, sequenceSkills: String) {
        guard !name.isEmpty, !sequenceSkills.isEmpty else { return }
        
        let backgroundContext = PersistenceController.shared.container.newBackgroundContext()
        backgroundContext.perform {
            let skill = Skill(context: backgroundContext)
            skill.id = UUID()
            skill.name = name
            skill.difficulty = difficulty
            skill.isSequence = true
            skill.sequenceSkills = sequenceSkills
            skill.section = backgroundContext.object(with: section.objectID) as? Section
            
            do {
                try backgroundContext.save()
                DispatchQueue.main.async {
                    self.newSkillName = ""
                    self.newSkillDifficulty = "Level Appropriate"
                    self.showingAddSkill = false
                }
            } catch {
                print("Failed to save context: \(error)")
            }
        }
    }
    
    func parseSequenceSkills(_ sequenceString: String) -> [String: Int] {
        let skills = sequenceString.components(separatedBy: "+")
        var skillCounts: [String: Int] = [:]
        
        for skill in skills {
            let trimmedSkill = skill.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmedSkill.isEmpty {
                skillCounts[trimmedSkill, default: 0] += 1
            }
        }
        
        return skillCounts
    }
    
    func getSequenceSkillCounts(for skill: Skill) -> [String: Int] {
        guard skill.isSequence, let sequenceSkills = skill.sequenceSkills else { return [:] }
        return parseSequenceSkills(sequenceSkills)
    }
    
    func deleteSkill(_ skill: Skill) {
        let backgroundContext = PersistenceController.shared.container.newBackgroundContext()
        backgroundContext.perform {
            let skillToDelete = backgroundContext.object(with: skill.objectID) as? Skill
            if let skillToDelete = skillToDelete {
                backgroundContext.delete(skillToDelete)
                do {
                    try backgroundContext.save()
                } catch {
                    print("Failed to save context: \(error)")
                }
            }
        }
    }
    
    func assignAthlete(_ athlete: Athlete, to skill: Skill) {
        // Ensure we're working with the correct context
        guard let _ = athlete.managedObjectContext,
              let skillContext = skill.managedObjectContext else {
            print("Error: Athlete or skill has no managed object context")
            return
        }
        
        // Use the same context as the skill to avoid context issues
        let workingContext = skillContext
        
        // Ensure the athlete is in the same context
        let athleteInContext = workingContext.object(with: athlete.objectID) as? Athlete
        guard let athleteToAssign = athleteInContext else {
            print("Error: Could not get athlete in working context")
            return
        }
        
        // Create a new skill instance for this athlete
        let newSkill = Skill(context: workingContext)
        newSkill.id = UUID()
        newSkill.name = skill.name
        newSkill.difficulty = skill.difficulty
        newSkill.isSequence = skill.isSequence
        newSkill.sequenceSkills = skill.sequenceSkills
        newSkill.section = skill.section
        
        // Add the athlete to the skill's athletes set
        newSkill.addToAthletes(athleteToAssign)
        
        do {
            try workingContext.save()
        } catch {
            print("Failed to save context: \(error)")
        }
    }
    
    func isAthleteAssigned(_ athlete: Athlete, to skill: Skill) -> Bool {
        // Check if there's already a skill instance for this athlete with the same name and section
        guard let skillContext = skill.managedObjectContext else {
            print("Error: Skill has no managed object context")
            return false
        }
        
        let request: NSFetchRequest<Skill> = Skill.fetchRequest()
        request.predicate = NSPredicate(format: "name == %@ AND section == %@ AND ANY athletes == %@", 
                                      skill.name ?? "", skill.section!, athlete)
        
        do {
            let existingSkills = try skillContext.fetch(request)
            return !existingSkills.isEmpty
        } catch {
            print("Failed to fetch skills: \(error)")
            return false
        }
    }
    
    func getSkillInstance(for athlete: Athlete, skillTemplate: Skill) -> Skill? {
        guard let skillContext = skillTemplate.managedObjectContext else {
            print("Error: Skill template has no managed object context")
            return nil
        }
        
        let request: NSFetchRequest<Skill> = Skill.fetchRequest()
        request.predicate = NSPredicate(format: "name == %@ AND section == %@ AND ANY athletes == %@", 
                                      skillTemplate.name ?? "", skillTemplate.section!, athlete)
        
        do {
            let existingSkills = try skillContext.fetch(request)
            return existingSkills.first
        } catch {
            print("Failed to fetch skill instance: \(error)")
            return nil
        }
    }
    
    func addOfficialSkills(to section: Section, level: Int) {
        guard let sectionContext = section.managedObjectContext else {
            print("Error: Section has no managed object context")
            return
        }
        
        let officialSkills = OfficialSkillsData.shared.getSkillsForLevel(level)
        
        for officialSkill in officialSkills {
            let skill = Skill(context: sectionContext)
            skill.id = UUID()
            skill.name = officialSkill.name
            skill.difficulty = officialSkill.difficulty
            skill.isSequence = officialSkill.isSequence
            skill.sequenceSkills = officialSkill.sequenceSkills
            skill.section = section
        }
        
        do {
            try sectionContext.save()
            print("Successfully added \(officialSkills.count) official Level \(level) skills")
        } catch {
            print("Failed to save official skills: \(error)")
        }
    }
    
    func addAllOfficialSkills(to section: Section) {
        guard let sectionContext = section.managedObjectContext else {
            print("Error: Section has no managed object context")
            return
        }
        
        let allOfficialSkills = OfficialSkillsData.shared.getAllSkills()
        
        for officialSkill in allOfficialSkills {
            let skill = Skill(context: sectionContext)
            skill.id = UUID()
            skill.name = officialSkill.name
            skill.difficulty = officialSkill.difficulty
            skill.isSequence = officialSkill.isSequence
            skill.sequenceSkills = officialSkill.sequenceSkills
            skill.section = section
        }
        
        do {
            try sectionContext.save()
            print("Successfully added \(allOfficialSkills.count) official skills from all levels")
        } catch {
            print("Failed to save official skills: \(error)")
        }
    }
}
