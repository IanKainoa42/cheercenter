import CoreData
import Foundation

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

/// Service focused on section management and organization
/// Handles section operations, caching, and statistics
class SkillSectionService: BaseCoreDataService {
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
        if TestConfig.kIsRunningTests {
            AppLogger.coreData(
                "SkillSectionService convenience init used during tests.", level: .warning)
        }
        self.init(context: PersistenceController.shared.container.viewContext)
    }

    // MARK: - Section Operations

    /// Get all unique section names for a routine
    func getSectionNames(for routine: Routine) -> [String] {
        // Check cache first
        let routineID = routine.objectID
        if let cached = cachedSectionNames[routineID] {
            return cached
        }

        guard let skills = routine.skills as? Set<Skill> else { return [] }

        // Pre-calculate section orders for O(1) lookup during sort
        var sectionOrders: [String: Int16] = [:]
        for skill in skills {
            if let name = skill.sectionName {
                if sectionOrders[name] == nil {
                    sectionOrders[name] = skill.sectionOrder
                }
            }
        }

        let result = Array(sectionOrders.keys).sorted { first, second in
            let order1 = sectionOrders[first] ?? 0
            let order2 = sectionOrders[second] ?? 0
            return order1 < order2
        }

        // Cache the result
        cachedSectionNames[routineID] = result
        return result
    }

    /// Get section statistics for a routine
    func getSectionStatistics(for routine: Routine) -> [String: SectionStats] {
        guard let skills = routine.skills as? Set<Skill> else { return [:] }

        // ⚡ Bolt: Single pass aggregation instead of Dictionary(grouping:)
        struct TempStats {
            var skillCount: Int = 0
            var assignedSkillsCount: Int = 0
            var totalAthletes: Int = 0
            var sectionOrder: Int16 = 0
        }

        var tempStatsMap: [String: TempStats] = [:]

        for skill in skills {
            let sectionName = CoreDataSafetyUtils.safeAccessRelationship { skill.sectionName ?? "Unassigned" } ?? "Unassigned"
            var current = tempStatsMap[sectionName] ?? TempStats()

            current.skillCount += 1
            if current.skillCount == 1 {
                current.sectionOrder = skill.sectionOrder
            }

            let athleteCount = skill.athletes?.count ?? 0
            if athleteCount > 0 {
                current.assignedSkillsCount += 1
                current.totalAthletes += athleteCount
            }

            tempStatsMap[sectionName] = current
        }

        var stats: [String: SectionStats] = [:]
        for (sectionName, temp) in tempStatsMap {
            stats[sectionName] = SectionStats(
                skillCount: temp.skillCount,
                assignedSkills: temp.assignedSkillsCount,
                totalAthletes: temp.totalAthletes,
                sectionOrder: temp.sectionOrder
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

        // Optimization: Using .lazy avoids allocating an intermediate array before calculating the max
        let maxOrder = skills.lazy.map { $0.sectionOrder }.max() ?? -1
        return maxOrder + 1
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
                    skill.isSpecialized = newName.localizedCaseInsensitiveContains("jump")
                }
            }
            try saveContext()
        } catch {
            setError("Failed to rename section: \(error.localizedDescription)")
        }
    }

    /// Delete a section by removing all skills in that section
    func deleteSection(named sectionName: String, in routine: Routine) {
        // Invalidate cache when deleting sections
        cachedSectionNames.removeValue(forKey: routine.objectID)

        guard let skills = routine.skills as? Set<Skill> else { return }

        let sectionSkills = skills.filter { skill in
            (CoreDataSafetyUtils.safeAccessRelationship { skill.sectionName }) == sectionName
        }

        do {
            for skill in sectionSkills {
                try deleteEntity(skill)
            }
            try saveContext()
        } catch {
            setError("Failed to delete section: \(error.localizedDescription)")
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
                    (CoreDataSafetyUtils.safeAccessRelationship { skill.sectionName })
                        == sectionName
                }
                for skill in sectionSkills {
                    try updateEntity(skill) { skill in
                        skill.sectionOrder = Int16(index)
                    }
                }
            }
            try saveContext()
        } catch {
            setError("Failed to reorder sections: \(error.localizedDescription)")
        }
    }

    // MARK: - Helper Methods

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
        "Jumps", "Stunts", "Max Stunt", "Pyramid 1", "Pyramid 2", "Dance",
    ]
}
