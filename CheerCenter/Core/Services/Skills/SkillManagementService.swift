import CoreData
import Foundation
import SwiftUI

/// Statistics for a routine section
struct SectionStats {
    let skillCount: Int
    let assignedSkills: Int
    let totalAthletes: Int
    let sectionOrder: Int16
    
    var isComplete: Bool {
        assignedSkills == skillCount && skillCount > 0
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
    // MARK: - Properties
    
    /// Cache for section names to avoid repeated sorting
    private var cachedSectionNames: [NSManagedObjectID: [String]] = [:]
    
    // MARK: - Initialization
    
    override init(context: NSManagedObjectContext) {
        super.init(context: context)
    }
    // Convenience initializer for production use (avoids triggering PersistenceController during tests)
    convenience init() {
        // Only access PersistenceController.shared when not in test mode
        guard !TestConfig.kIsRunningTests else {
            fatalError("SkillManagementService convenience initializer should not be used during tests. Use init(context:) instead.")
        }
        self.init(context: PersistenceController.shared.container.viewContext)
    }
    
    /// Add a skill to a routine with section metadata
    func addSkill(to routine: Routine, name: String, difficulty: String, sectionName: String, sectionNumber: Int16, isSequence: Bool = false, sequenceSkills: String? = nil, categoryName: String? = nil) -> Skill? {
        // Invalidate cache when adding skills
        cachedSectionNames.removeValue(forKey: routine.objectID)
        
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
            
            // Automatically assign stunt group for stunt/toss skills
            if let skill = skill as? Skill, isStuntOrTossSkill(name) {
                print("🎯 Detected stunt/toss skill: '\(name)' - will assign stunt group")
                assignStuntGroupToSkill(skill, in: routine)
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
        // Invalidate cache when moving skills
        if let routine = skill.routine {
            cachedSectionNames.removeValue(forKey: routine.objectID)
        }
        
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
        // Invalidate cache when reordering sections
        cachedSectionNames.removeValue(forKey: routine.objectID)
        
        guard let skills = routine.skills as? Set<Skill> else { return }
        
        do {
            for (index, sectionName) in newOrder.enumerated() {
                let sectionSkills = skills.filter { skill in
            (CoreDataSafetyUtils.safeAccessRelationship { skill.sectionName }) == sectionName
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
        // Check cache first
        let routineID = routine.objectID
        if let cached = cachedSectionNames[routineID] {
            return cached
        }
        
        guard let skills = routine.skills as? Set<Skill> else { return [] }
        
        let sectionNames = skills.compactMap { skill in
            skill.sectionName
        }
        let result = Array(Set(sectionNames)).sorted { first, second in
            let order1 = skills.first { skill in
                skill.sectionName == first
            }?.sectionOrder ?? 0
            let order2 = skills.first { skill in
                skill.sectionName == second
            }?.sectionOrder ?? 0
            return order1 < order2
        }
        
        // Cache the result
        cachedSectionNames[routineID] = result
        return result
    }
    
    /// Get skills for a specific section
    func getSkills(for sectionName: String, in routine: Routine) -> [Skill] {
        guard let skills = routine.skills as? Set<Skill> else { return [] }
        
        return skills
            .filter { skill in
                skill.sectionName == sectionName
            }
            .sorted { lhs, rhs in
                let lhsName = lhs.name ?? ""
                let rhsName = rhs.name ?? ""
                return (lhs.sectionOrder, lhsName) < (rhs.sectionOrder, rhsName)
            }
    }
    
    /// Rename a section by updating all skills in that section
    func renameSection(from oldName: String, to newName: String, in routine: Routine) {
        // Invalidate cache when renaming sections
        cachedSectionNames.removeValue(forKey: routine.objectID)
        
        guard let skills = routine.skills as? Set<Skill> else { return }
        
        let sectionSkills = skills.filter { skill in
            (CoreDataSafetyUtils.safeAccessRelationship { skill.sectionName }) == oldName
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
            (CoreDataSafetyUtils.safeAccessRelationship { skill.sectionName }) ?? "Unassigned"
        }
        
        var stats: [String: SectionStats] = [:]
        
        for (sectionName, sectionSkills) in groupedSkills {
            let assignedSkills = sectionSkills.filter { !($0.athletes?.allObjects.isEmpty ?? true) }
            let totalAthletes = sectionSkills.compactMap { $0.athletes?.count }.reduce(0, +)
            
            stats[sectionName ?? "Unknown"] = SectionStats(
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
            CoreDataSafetyUtils.safeAccessRelationship { skill.sectionName }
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
            (CoreDataSafetyUtils.safeAccessRelationship { skill.sectionName }) == sectionName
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
            (CoreDataSafetyUtils.safeAccessRelationship { skill.sectionName }) == sectionName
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
    
    // MARK: - Automatic Stunt Group Assignment
    
    /// Check if a skill is a stunt or toss skill that requires a stunt group
    private func isStuntOrTossSkill(_ skillName: String) -> Bool {
        let normalized = skillName.lowercased()
        
        // Use the official skills data service for accurate classification
        if OfficialSkillsData.shared.isStuntSkill(skillName) ||
            OfficialSkillsData.shared.isTossSkill(skillName) {
            return true
        }
        
        // Manual heuristics for user-defined names
        if normalized.contains("stunt") ||
            normalized.contains("pyramid") ||
            normalized.contains("liberty") ||
            normalized.contains("cupie") ||
            normalized.contains("rewind") ||
            normalized.contains("full up") ||
            normalized.contains("basket") ||
            normalized.contains("toss") ||
            normalized.contains("ball up") {
            return true
        }
        
        return false
    }
    
    /// Automatically assign a stunt group to a stunt/toss skill
    private func assignStuntGroupToSkill(_ skill: Skill, in routine: Routine) {
        guard let team = routine.team else { 
            print("🚫 No team found for routine")
            return 
        }
        
        // Check if skill already has a stunt group assigned
        if let existingGroups = skill.stuntGroups, existingGroups.count > 0 {
            print("✅ Skill '\(skill.name ?? "Unknown")' already has stunt group assigned")
            return // Already has a stunt group
        }
        
        print("🎯 Assigning stunt group to skill: '\(skill.name ?? "Unknown")'")
        
        // Find or create an available stunt group for this skill
        if let availableGroup = findAvailableStuntGroup(for: skill, in: team) {
            // Assign existing group
            skill.addToStuntGroups(availableGroup)
            print("✅ Assigned existing stunt group '\(availableGroup.name ?? "Unknown")' to skill '\(skill.name ?? "Unknown")'")
        } else {
            // Create new stunt group
            createStuntGroupForSkill(skill, in: team)
            print("✅ Created new stunt group for skill '\(skill.name ?? "Unknown")'")
        }
    }
    
    /// Find an available stunt group that can perform this skill
    private func findAvailableStuntGroup(for skill: Skill, in team: Team) -> StuntGroup? {
        guard let teamGroups = team.stuntGroups as? Set<StuntGroup> else { return nil }
        
        // Look for a group that doesn't have any skills assigned yet
        for group in teamGroups {
            if let groupSkills = group.skills, groupSkills.count == 0 {
                return group
            }
        }
        
        return nil
    }
    
    /// Create a new stunt group for a skill
    private func createStuntGroupForSkill(_ skill: Skill, in team: Team) {
        do {
            let stuntGroup = try createEntity(entityName: "StuntGroup") { group in
                guard let group = group as? StuntGroup else { return }
                
                group.id = UUID()
                group.name = generateStuntGroupName(for: skill)
                group.createdDate = Date()
                group.team = team
            }
            
            if let stuntGroup = stuntGroup as? StuntGroup {
                // Assign the stunt group to the skill
                skill.addToStuntGroups(stuntGroup)
            }
        } catch {
            setError("Failed to create stunt group: \(error.localizedDescription)")
        }
    }
    
    /// Generate a name for a stunt group based on the skill
    private func generateStuntGroupName(for skill: Skill) -> String {
        StuntGroupNamingUtils.generateName(for: skill)
    }
    
    /// Assign stunt groups to all existing stunt/toss skills in a routine that don't have them
    func assignStuntGroupsToExistingSkills(in routine: Routine) {
        guard let skills = routine.skills as? Set<Skill> else { 
            print("🚫 No skills found in routine")
            return 
        }
        
        print("🔍 Checking \(skills.count) skills for stunt group assignment")
        
        let stuntSkills = skills.filter { isStuntOrTossSkill($0.name ?? "") }
        print("🎯 Found \(stuntSkills.count) stunt/toss skills that need stunt groups")
        
        for skill in stuntSkills {
            assignStuntGroupToSkill(skill, in: routine)
        }
    }
    
    /// Ensure each stunt group performs exactly one skill (remove duplicates if any)
    func ensureOneSkillPerGroup(in routine: Routine) {
        guard let skills = routine.skills as? Set<Skill> else { return }
        
        // Group skills by their stunt groups
        var groupToSkills: [StuntGroup: [Skill]] = [:]
        
        for skill in skills {
            if let stuntGroups = skill.stuntGroups as? Set<StuntGroup> {
                for group in stuntGroups {
                    groupToSkills[group, default: []].append(skill)
                }
            }
        }
        
        // For groups with multiple skills, keep only the first one
        for (group, assignedSkills) in groupToSkills {
            if assignedSkills.count > 1 {
                // Keep the first skill, remove others from this group
                let skillsToRemove = Array(assignedSkills.dropFirst())
                for skill in skillsToRemove {
                    skill.removeFromStuntGroups(group)
                }
            }
        }
    }
}
