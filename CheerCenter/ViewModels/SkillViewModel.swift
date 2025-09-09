import CoreData

class SkillViewModel: ObservableObject {
    @Published var showingAddSkill = false
    @Published var newSkillName = ""
    @Published var newSkillDifficulty = "Level Appropriate"
    
    private let context = PersistenceController.shared.container.viewContext
    private let backgroundContext = PersistenceController.shared.container.newBackgroundContext()
    
    init() {
        // Configure background context for better performance
        backgroundContext.automaticallyMergesChangesFromParent = true
        backgroundContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }
    
    let difficultyLevels = ["Level Appropriate", "Advanced Level Appropriate", "Elite Level Appropriate"]
    
    func addSkill(to section: Section, name: String, difficulty: String) {
        guard !name.isEmpty else { return }
        
        backgroundContext.perform { [weak self] in
            guard let self = self else { return }
            
            let skill = Skill(context: self.backgroundContext)
            skill.id = UUID()
            skill.name = name
            skill.difficulty = difficulty
            skill.isSequence = false
            skill.section = self.backgroundContext.object(with: section.objectID) as? Section
            
            do {
                try self.backgroundContext.save()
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
        
        backgroundContext.perform { [weak self] in
            guard let self = self else { return }
            
            let skill = Skill(context: self.backgroundContext)
            skill.id = UUID()
            skill.name = name
            skill.difficulty = difficulty
            skill.isSequence = true
            skill.sequenceSkills = sequenceSkills
            skill.section = self.backgroundContext.object(with: section.objectID) as? Section
            
            do {
                try self.backgroundContext.save()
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
        backgroundContext.perform { [weak self] in
            guard let self = self else { return }
            
            let skillToDelete = self.backgroundContext.object(with: skill.objectID) as? Skill
            if let skillToDelete = skillToDelete {
                self.backgroundContext.delete(skillToDelete)
                do {
                    try self.backgroundContext.save()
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
    
    // MARK: - Stunt Group Assignment Methods
    
    func assignStuntGroup(_ stuntGroup: StuntGroup, to skill: Skill) {
        guard let skillContext = skill.managedObjectContext else {
            print("Error: Skill has no managed object context")
            return
        }
        
        let workingContext = skillContext
        
        // Ensure the stunt group is in the same context
        let stuntGroupInContext = workingContext.object(with: stuntGroup.objectID) as? StuntGroup
        guard let stuntGroupToAssign = stuntGroupInContext else {
            print("Error: Could not get stunt group in working context")
            return
        }
        
        // Create a new skill instance for this stunt group
        let newSkill = Skill(context: workingContext)
        newSkill.id = UUID()
        newSkill.name = skill.name
        newSkill.difficulty = skill.difficulty
        newSkill.isSequence = skill.isSequence
        newSkill.sequenceSkills = skill.sequenceSkills
        newSkill.section = skill.section
        newSkill.stuntGroup = stuntGroupToAssign
        
        do {
            try workingContext.save()
        } catch {
            print("Failed to save context: \(error)")
        }
    }
    
    func unassignStuntGroup(_ stuntGroup: StuntGroup, from skill: Skill) {
        guard let skillContext = skill.managedObjectContext else {
            print("Error: Skill has no managed object context")
            return
        }
        
        let request: NSFetchRequest<Skill> = Skill.fetchRequest()
        request.predicate = NSPredicate(format: "name == %@ AND section == %@ AND stuntGroup == %@", 
                                      skill.name ?? "", skill.section!, stuntGroup)
        
        do {
            let existingSkills = try skillContext.fetch(request)
            for skillToDelete in existingSkills {
                skillContext.delete(skillToDelete)
            }
            try skillContext.save()
        } catch {
            print("Failed to unassign stunt group: \(error)")
        }
    }
    
    func isStuntGroupAssigned(_ stuntGroup: StuntGroup, to skill: Skill) -> Bool {
        guard let skillContext = skill.managedObjectContext else {
            print("Error: Skill has no managed object context")
            return false
        }
        
        let request: NSFetchRequest<Skill> = Skill.fetchRequest()
        request.predicate = NSPredicate(format: "name == %@ AND section == %@ AND stuntGroup == %@", 
                                      skill.name ?? "", skill.section!, stuntGroup)
        
        do {
            let existingSkills = try skillContext.fetch(request)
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
        backgroundContext.perform { [weak self] in
            guard let self = self else { return }
            
            let sectionInContext = self.backgroundContext.object(with: section.objectID) as? Section
            guard let sectionInContext = sectionInContext else {
                print("Error: Could not get section in background context")
                return
            }
            
            // Create all skills in batch
            for officialSkill in skills {
                let skill = Skill(context: self.backgroundContext)
                skill.id = UUID()
                skill.name = officialSkill.name
                skill.difficulty = officialSkill.difficulty
                skill.isSequence = officialSkill.isSequence
                skill.sequenceSkills = officialSkill.sequenceSkills
                skill.section = sectionInContext
            }
            
            do {
                try self.backgroundContext.save()
                print("Successfully added \(skills.count) official Level \(level) skills")
            } catch {
                print("Failed to save official skills: \(error)")
            }
        }
    }
    
    func addAllOfficialSkills(to section: Section) {
        let allOfficialSkills = OfficialSkillsData.shared.getAllSkills()
        addSkillsBatch(to: section, skills: allOfficialSkills, level: 0) // 0 indicates all levels
    }
    
    /// Update skill with automatic name synchronization
    func updateSkill(_ skill: Skill, name: String, difficulty: String, isNameCustomized: Bool = false) {
        backgroundContext.perform { [weak self] in
            guard let self = self else { return }
            
            let skillInContext = self.backgroundContext.object(with: skill.objectID) as? Skill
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
                try self.backgroundContext.save()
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
}
