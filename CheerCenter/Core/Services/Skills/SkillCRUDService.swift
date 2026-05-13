import CoreData
import Foundation

/// Service focused on basic CRUD operations for skills
/// Handles skill creation, deletion, and basic updates
class SkillCRUDService: BaseCoreDataService {
    // Cache for categories to prevent redundant database queries during batch updates
    private var categoryCache: [String: SkillCategory] = [:]

    // MARK: - Initialization

    override init(context: NSManagedObjectContext) {
        super.init(context: context)
    }

    // Convenience initializer for production use (avoids triggering PersistenceController during tests)
    convenience init() {
        // Only access PersistenceController.shared when not in test mode
        if TestConfig.kIsRunningTests {
            AppLogger.coreData(
                "SkillCRUDService convenience init used during tests.", level: .warning)
        }
        self.init(context: PersistenceController.shared.container.viewContext)
    }

    // MARK: - Basic CRUD Operations

    /// Add a skill to a routine with basic metadata
    func addSkill(
        to routine: Routine, name: String, difficulty: String, sectionName: String,
        sectionNumber: Int16, isSequence: Bool = false, sequenceSkills: String? = nil,
        categoryName: String? = nil
    ) -> Skill? {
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
                skill.isSpecialized = sectionName.localizedCaseInsensitiveContains("jump")
                skill.routine = routine
                skill.sectionOrder = sectionNumber

                if let sequenceSkills = sequenceSkills {
                    skill.sequenceSkills = sequenceSkills
                }

                // Assign category if provided
                if let categoryName = categoryName {
                    skill.category = self.getOrCreateCategory(named: categoryName)
                }
            }

            try saveContext()
            return skill as? Skill
        } catch {
            setError("Failed to add skill: \(error.localizedDescription)")
            return nil
        }
    }

    /// Delete a skill
    func deleteSkill(_ skill: Skill) {
        do {
            try deleteEntity(skill)
            try saveContext()
        } catch {
            setError("Failed to delete skill: \(error.localizedDescription)")
        }
    }

    /// Update basic skill properties
    func updateSkill(
        _ skill: Skill, name: String? = nil, difficulty: String? = nil, sectionName: String? = nil,
        sectionNumber: Int16? = nil, categoryName: String? = nil
    ) {
        do {
            try updateEntity(skill) { skill in
                if let name = name {
                    skill.name = name
                }
                if let difficulty = difficulty {
                    skill.difficulty = difficulty
                }
                if let sectionName = sectionName {
                    skill.sectionName = sectionName
                    skill.sectionType = determineSectionType(from: sectionName)
                    skill.isSpecialized = sectionName.localizedCaseInsensitiveContains("jump")
                }
                if let sectionNumber = sectionNumber {
                    skill.sectionOrder = sectionNumber
                }

                // Assign category if provided
                if let categoryName = categoryName {
                    skill.category = self.getOrCreateCategory(named: categoryName)
                }
            }
            try saveContext()
        } catch {
            setError("Failed to update skill: \(error.localizedDescription)")
        }
    }

    /// Get skills for a specific routine
    func getSkills(for routine: Routine) -> [Skill] {
        guard let skills = routine.skills as? Set<Skill> else { return [] }
        return skills.sorted { lhs, rhs in
            (lhs.sectionOrder, lhs.name ?? "") < (rhs.sectionOrder, rhs.name ?? "")
        }
    }

    /// Get skills for a specific section
    func getSkills(for sectionName: String, in routine: Routine) -> [Skill] {
        guard let skills = routine.skills as? Set<Skill> else { return [] }

        return
            skills
            .filter { skill in
                skill.sectionName == sectionName
            }
            .sorted { lhs, rhs in
                let lhsName = lhs.name ?? ""
                let rhsName = rhs.name ?? ""
                return (lhs.sectionOrder, lhsName) < (rhs.sectionOrder, rhsName)
            }
    }

    // MARK: - Helper Methods

    /// Gets a cached category or fetches/creates it to prevent redundant database queries
    private func getOrCreateCategory(named categoryName: String) -> SkillCategory {
        // 1. Check local cache first
        if let cachedCategory = categoryCache[categoryName] {
            return cachedCategory
        }

        // 2. Fetch from database
        let request: NSFetchRequest<SkillCategory> = SkillCategory.fetchRequest()
        request.predicate = NSPredicate(format: "name == %@", categoryName)

        do {
            let results = try context.fetch(request)
            if let category = results.first {
                categoryCache[categoryName] = category
                return category
            } else {
                // 3. Create if it doesn't exist
                let newCategory = SkillCategory(context: context)
                newCategory.id = UUID()
                newCategory.name = categoryName
                newCategory.displayOrder = 0
                newCategory.isMainCategory = false
                categoryCache[categoryName] = newCategory
                return newCategory
            }
        } catch {
            AppLogger.error(
                "Failed to fetch SkillCategory '\(categoryName)': \(error.localizedDescription)",
                category: .coreData)
            // Create new category as fallback to prevent breaking the operation
            let newCategory = SkillCategory(context: context)
            newCategory.id = UUID()
            newCategory.name = categoryName
            newCategory.displayOrder = 0
            newCategory.isMainCategory = false
            return newCategory
        }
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
}
