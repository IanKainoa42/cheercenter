import CoreData
import Foundation

/// Service focused on stunt group assignment and management
/// Handles automatic stunt group assignment logic for stunt/toss skills
class SkillStuntAssignmentService: BaseCoreDataService {
    // MARK: - Initialization

    override init(context: NSManagedObjectContext) {
        super.init(context: context)
    }

    // Convenience initializer for production use (avoids triggering PersistenceController during tests)
    convenience init() {
        // Only access PersistenceController.shared when not in test mode
        guard !TestConfig.kIsRunningTests else {
            fatalError(
                "SkillStuntAssignmentService convenience initializer should not be used during tests. Use init(context:) instead."
            )
        }
        self.init(context: PersistenceController.shared.container.viewContext)
    }

    // MARK: - Stunt Group Assignment

    /// Check if a skill is a stunt or toss skill that requires a stunt group
    func isStuntOrTossSkill(_ skillName: String) -> Bool {
        let normalized = skillName.lowercased()

        // Use the official skills data service for accurate classification
        if OfficialSkillsData.shared.isStuntSkillName(skillName)
            || OfficialSkillsData.shared.isTossSkillName(skillName)
        {
            return true
        }

        // Manual heuristics for user-defined names
        if normalized.contains("stunt") || normalized.contains("pyramid")
            || normalized.contains("liberty") || normalized.contains("cupie")
            || normalized.contains("rewind") || normalized.contains("full up")
            || normalized.contains("basket") || normalized.contains("toss")
            || normalized.contains("ball up")
        {
            return true
        }

        return false
    }

    /// Automatically assign a stunt group to a stunt/toss skill
    func assignStuntGroupToSkill(_ skill: Skill, in routine: Routine) {
        guard let team = routine.team else {
            AppLogger.business("No team found for routine", level: .warning)
            return
        }

        // Check if skill already has a stunt group assigned
        if let existingGroups = skill.stuntGroups, existingGroups.count > 0 {
            AppLogger.business(
                "Skill '\(skill.name ?? "Unknown")' already has stunt group assigned", level: .info)
            return  // Already has a stunt group
        }

        AppLogger.business(
            "Assigning stunt group to skill: '\(skill.name ?? "Unknown")'", level: .info)

        // Find or create an available stunt group for this skill
        if let availableGroup = findAvailableStuntGroup(for: skill, in: team) {
            // Assign existing group
            skill.addToStuntGroups(availableGroup)
            AppLogger.business(
                "Assigned existing stunt group '\(availableGroup.name ?? "Unknown")' to skill '\(skill.name ?? "Unknown")'",
                level: .info)
        } else {
            // Create new stunt group
            createStuntGroupForSkill(skill, in: team)
            AppLogger.business(
                "Created new stunt group for skill '\(skill.name ?? "Unknown")'", level: .info)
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
                group.name = generateStuntGroupName(for: skill, team: team)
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
    private func generateStuntGroupName(for skill: Skill, team: Team) -> String {
        StuntGroupNamingUtils.generateName(for: skill, team: team, context: context)
    }

    /// Assign stunt groups to all existing stunt/toss skills in a routine that don't have them
    func assignStuntGroupsToExistingSkills(in routine: Routine) {
        guard let skills = routine.skills as? Set<Skill> else {
            AppLogger.business("No skills found in routine", level: .warning)
            return
        }

        AppLogger.business(
            "Checking \(skills.count) skills for stunt group assignment", level: .info)

        let stuntSkills = skills.filter { isStuntOrTossSkill($0.name ?? "") }
        AppLogger.business(
            "Found \(stuntSkills.count) stunt/toss skills that need stunt groups", level: .info)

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

    /// Get all stunt groups for a team
    func getStuntGroups(for team: Team) -> [StuntGroup] {
        guard let stuntGroups = team.stuntGroups as? Set<StuntGroup> else { return [] }
        return Array(stuntGroups).sorted { ($0.name ?? "") < ($1.name ?? "") }
    }

    /// Get available stunt groups (not assigned to any skills)
    func getAvailableStuntGroups(for team: Team) -> [StuntGroup] {
        let allGroups = getStuntGroups(for: team)
        return allGroups.filter { group in
            let assignedSkills = group.skills?.count ?? 0
            return assignedSkills == 0
        }
    }

    /// Get stunt groups assigned to a skill
    func getStuntGroups(for skill: Skill) -> [StuntGroup] {
        guard let stuntGroups = skill.stuntGroups as? Set<StuntGroup> else { return [] }
        return Array(stuntGroups).sorted { ($0.name ?? "") < ($1.name ?? "") }
    }

    // MARK: - Manual Assignment

    /// Assign a specific stunt group to a skill
    func assignStuntGroup(_ group: StuntGroup, to skill: Skill) {
        // Check if already assigned
        if let currentGroups = skill.stuntGroups as? Set<StuntGroup>, currentGroups.contains(group)
        {
            return
        }

        skill.addToStuntGroups(group)
        AppLogger.business(
            "Manually assigned stunt group '\(group.name ?? "Unknown")' to skill '\(skill.name ?? "Unknown")'",
            level: .info)
    }

    /// Unassign a specific stunt group from a skill
    func unassignStuntGroup(_ group: StuntGroup, from skill: Skill) {
        skill.removeFromStuntGroups(group)
        AppLogger.business(
            "Manually unassigned stunt group '\(group.name ?? "Unknown")' from skill '\(skill.name ?? "Unknown")'",
            level: .info)
    }

    /// Toggle assignment of a stunt group to a skill
    func toggleStuntGroupAssignment(group: StuntGroup, skill: Skill) {
        if let currentGroups = skill.stuntGroups as? Set<StuntGroup>, currentGroups.contains(group)
        {
            unassignStuntGroup(group, from: skill)
        } else {
            assignStuntGroup(group, to: skill)
        }
    }
}
