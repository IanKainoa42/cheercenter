import CoreData

class SkillViewModel: ObservableObject {
    @Published var showingAddSkill = false
    @Published var newSkillName = ""
    @Published var newSkillDifficulty = "Level Appropriate"
    
    private let context = PersistenceController.shared.container.viewContext
    
    let difficultyLevels = ["Level Appropriate", "Advanced Level Appropriate", "Elite Level Appropriate"]
    
    func addSkill(to section: Section, name: String, difficulty: String) {
        guard !name.isEmpty else { return }
        
        let skill = Skill(context: context)
        skill.id = UUID()
        skill.name = name
        skill.difficulty = difficulty
        skill.isSequence = false
        skill.section = section
        
        do {
            try context.save()
            newSkillName = ""
            newSkillDifficulty = "Level Appropriate"
            showingAddSkill = false
        } catch {
            print("Failed to save skill: \(error)")
        }
    }
    
    func addSkillSequence(to section: Section, name: String, difficulty: String, sequenceSkills: String) {
        guard !name.isEmpty, !sequenceSkills.isEmpty else { return }
        
        let skill = Skill(context: context)
        skill.id = UUID()
        skill.name = name
        skill.difficulty = difficulty
        skill.isSequence = true
        skill.sequenceSkills = sequenceSkills
        skill.section = section
        
        do {
            try context.save()
            newSkillName = ""
            newSkillDifficulty = "Level Appropriate"
            showingAddSkill = false
        } catch {
            print("Failed to save skill sequence: \(error)")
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
        context.delete(skill)
        do {
            try context.save()
        } catch {
            print("Failed to delete skill: \(error)")
        }
    }
    
    func assignAthlete(_ athlete: Athlete, to skill: Skill) {
        // Use the main context to avoid context mixing issues
        let workingContext = context
        
        // Get objects in the working context
        let athleteInContext = workingContext.object(with: athlete.objectID) as? Athlete
        let skillInContext = workingContext.object(with: skill.objectID) as? Skill
        
        guard let athleteToAssign = athleteInContext,
              let skillTemplate = skillInContext else {
            print("Error: Could not get objects in working context")
            return
        }
        
        // Create a new skill instance for this athlete
        let newSkill = Skill(context: workingContext)
        newSkill.id = UUID()
        newSkill.name = skillTemplate.name
        newSkill.difficulty = skillTemplate.difficulty
        newSkill.isSequence = skillTemplate.isSequence
        newSkill.sequenceSkills = skillTemplate.sequenceSkills
        newSkill.section = skillTemplate.section
        
        // Add the athlete to the skill's athletes set
        newSkill.addToAthletes(athleteToAssign)
        
        do {
            try workingContext.save()
        } catch {
            print("Failed to save context: \(error)")
        }
    }
    
    func isAthleteAssigned(_ athlete: Athlete, to skill: Skill) -> Bool {
        // Use the main context for consistency
        let workingContext = context
        
        // Get objects in the working context
        let athleteInContext = workingContext.object(with: athlete.objectID) as? Athlete
        let skillInContext = workingContext.object(with: skill.objectID) as? Skill
        
        guard let athleteToCheck = athleteInContext,
              let skillTemplate = skillInContext else {
            print("Error: Could not get objects in working context")
            return false
        }
        
        let request: NSFetchRequest<Skill> = Skill.fetchRequest()
        request.predicate = NSPredicate(format: "name == %@ AND section == %@ AND ANY athletes == %@", 
                                      skillTemplate.name ?? "", skillTemplate.section!, athleteToCheck)
        
        do {
            let existingSkills = try workingContext.fetch(request)
            return !existingSkills.isEmpty
        } catch {
            print("Failed to fetch skills: \(error)")
            return false
        }
    }
    
    func getSkillInstance(for athlete: Athlete, skillTemplate: Skill) -> Skill? {
        // Use the main context for consistency
        let workingContext = context
        
        // Get objects in the working context
        let athleteInContext = workingContext.object(with: athlete.objectID) as? Athlete
        let skillInContext = workingContext.object(with: skillTemplate.objectID) as? Skill
        
        guard let athleteToCheck = athleteInContext,
              let skillTemplateInContext = skillInContext else {
            print("Error: Could not get objects in working context")
            return nil
        }
        
        let request: NSFetchRequest<Skill> = Skill.fetchRequest()
        request.predicate = NSPredicate(format: "name == %@ AND section == %@ AND ANY athletes == %@", 
                                      skillTemplateInContext.name ?? "", skillTemplateInContext.section!, athleteToCheck)
        
        do {
            let existingSkills = try workingContext.fetch(request)
            return existingSkills.first
        } catch {
            print("Failed to fetch skill instance: \(error)")
            return nil
        }
    }
    
    // MARK: - Stunt Group Assignment Methods
    
    func assignStuntGroup(_ stuntGroup: StuntGroup, to skill: Skill) {
        // Use the main context for consistency
        let workingContext = context
        
        // Get objects in the working context
        let stuntGroupInContext = workingContext.object(with: stuntGroup.objectID) as? StuntGroup
        let skillInContext = workingContext.object(with: skill.objectID) as? Skill
        
        guard let stuntGroupToAssign = stuntGroupInContext,
              let skillTemplate = skillInContext else {
            print("Error: Could not get objects in working context")
            return
        }
        
        // Create a new skill instance for this stunt group
        let newSkill = Skill(context: workingContext)
        newSkill.id = UUID()
        newSkill.name = skillTemplate.name
        newSkill.difficulty = skillTemplate.difficulty
        newSkill.isSequence = skillTemplate.isSequence
        newSkill.sequenceSkills = skillTemplate.sequenceSkills
        newSkill.section = skillTemplate.section
        newSkill.stuntGroup = stuntGroupToAssign
        
        do {
            try workingContext.save()
        } catch {
            print("Failed to save context: \(error)")
        }
    }
    
    func unassignStuntGroup(_ stuntGroup: StuntGroup, from skill: Skill) {
        // Use the main context for consistency
        let workingContext = context
        
        // Get objects in the working context
        let stuntGroupInContext = workingContext.object(with: stuntGroup.objectID) as? StuntGroup
        let skillInContext = workingContext.object(with: skill.objectID) as? Skill
        
        guard let stuntGroupToCheck = stuntGroupInContext,
              let skillTemplate = skillInContext else {
            print("Error: Could not get objects in working context")
            return
        }
        
        let request: NSFetchRequest<Skill> = Skill.fetchRequest()
        request.predicate = NSPredicate(format: "name == %@ AND section == %@ AND stuntGroup == %@", 
                                      skillTemplate.name ?? "", skillTemplate.section!, stuntGroupToCheck)
        
        do {
            let existingSkills = try workingContext.fetch(request)
            for skillToDelete in existingSkills {
                workingContext.delete(skillToDelete)
            }
            try workingContext.save()
        } catch {
            print("Failed to unassign stunt group: \(error)")
        }
    }
    
    func isStuntGroupAssigned(_ stuntGroup: StuntGroup, to skill: Skill) -> Bool {
        // Use the main context for consistency
        let workingContext = context
        
        // Get objects in the working context
        let stuntGroupInContext = workingContext.object(with: stuntGroup.objectID) as? StuntGroup
        let skillInContext = workingContext.object(with: skill.objectID) as? Skill
        
        guard let stuntGroupToCheck = stuntGroupInContext,
              let skillTemplate = skillInContext else {
            print("Error: Could not get objects in working context")
            return false
        }
        
        let request: NSFetchRequest<Skill> = Skill.fetchRequest()
        request.predicate = NSPredicate(format: "name == %@ AND section == %@ AND stuntGroup == %@", 
                                      skillTemplate.name ?? "", skillTemplate.section!, stuntGroupToCheck)
        
        do {
            let existingSkills = try workingContext.fetch(request)
            return !existingSkills.isEmpty
        } catch {
            print("Failed to fetch stunt group skills: \(error)")
            return false
        }
    }
    
    func isStuntSkill(_ skillName: String) -> Bool {
        let stuntCategories = [
            "Stunts - Release Style",
            "Stunts - Inversion Style", 
            "Stunts - Twisting",
            "Stunts - Combination/Other",
            "Stunts - Dismount"
        ]
        
        let stuntSkills = OfficialSkillsData.shared.getAllSkills()
            .filter { stuntCategories.contains($0.category) }
            .map { $0.name.uppercased() }
        
        return stuntSkills.contains(skillName.uppercased())
    }
    
    func addOfficialSkills(to section: Section, level: Int) {
        let officialSkills = OfficialSkillsData.shared.getSkillsForLevel(level)
        addSkillsBatch(to: section, skills: officialSkills, level: level)
    }
    
    private func addSkillsBatch(to section: Section, skills: [OfficialSkill], level: Int) {
        context.perform { [weak self] in
            guard let self = self else { return }
            
            // Ensure we're on the main thread for UI updates
            DispatchQueue.main.async {
                let sectionInContext = self.context.object(with: section.objectID) as? Section
                guard let sectionInContext = sectionInContext else {
                    print("Error: Could not get section in context")
                    return
                }
                
                // Create all skills in batch
                for officialSkill in skills {
                    let skill = Skill(context: self.context)
                    skill.id = UUID()
                    skill.name = officialSkill.name
                    skill.difficulty = officialSkill.difficulty
                    skill.isSequence = officialSkill.isSequence
                    skill.sequenceSkills = officialSkill.sequenceSkills
                    skill.section = sectionInContext
                }
                
                do {
                    try self.context.save()
                    print("Successfully added \(skills.count) official Level \(level) skills")
                } catch {
                    print("Failed to save official skills: \(error)")
                }
            }
        }
    }
    
    func addAllOfficialSkills(to section: Section) {
        let allOfficialSkills = OfficialSkillsData.shared.getAllSkills()
        addSkillsBatch(to: section, skills: allOfficialSkills, level: 0) // 0 indicates all levels
    }
    
    /// Update skill with automatic name synchronization
    func updateSkill(_ skill: Skill, name: String, difficulty: String, isNameCustomized: Bool = false) {
        context.perform { [weak self] in
            guard let self = self else { return }
            
            let skillInContext = self.context.object(with: skill.objectID) as? Skill
            guard let skillToUpdate = skillInContext else { return }
            
            // Update difficulty
            skillToUpdate.difficulty = difficulty
            
            // Update name - either use provided name or auto-generate based on difficulty
            if isNameCustomized {
                skillToUpdate.name = name
            } else {
                skillToUpdate.name = self.getDefaultNameForDifficulty(difficulty)
            }
            
            do {
                try self.context.save()
            } catch {
                print("Failed to update skill: \(error)")
            }
        }
    }
    
    /// Get the default name for a given difficulty level
    private func getDefaultNameForDifficulty(_ difficulty: String) -> String {
        switch difficulty {
        case "Level Appropriate":
            return "Level Appropriate Skill"
        case "Advanced Level Appropriate":
            return "Advanced Level Appropriate Skill"
        case "Elite Level Appropriate":
            return "Elite Level Appropriate Skill"
        default:
            return difficulty
        }
    }
    
    /// Replace a skill with a new official skill
    func replaceSkill(_ skill: Skill, with officialSkill: OfficialSkill) {
        context.perform { [weak self] in
            guard let self = self else { return }
            
            let skillInContext = self.context.object(with: skill.objectID) as? Skill
            guard let skillToUpdate = skillInContext else { return }
            
            // Update all properties with the new official skill data
            skillToUpdate.name = officialSkill.name
            skillToUpdate.difficulty = officialSkill.difficulty
            skillToUpdate.isSequence = officialSkill.isSequence
            skillToUpdate.sequenceSkills = officialSkill.sequenceSkills
            
            do {
                try self.context.save()
            } catch {
                print("Failed to replace skill: \(error)")
            }
        }
    }
}
