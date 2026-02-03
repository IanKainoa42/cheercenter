//
//  SkillViewModel+Assignment.swift
//  CheerCenter
//
//  Created by Ian Richardson on 12/20/24.
//

import CoreData
import Foundation

extension SkillViewModel {
    // MARK: - Athlete Assignment

    /// Assign an athlete to a skill
    /// - Note: Validates that the skill is not a stunt/toss skill before allowing individual athlete assignment
    func assignAthlete(
        _ athlete: Athlete, to skill: Skill, context: NSManagedObjectContext
    ) {
        // Validate that this is not a stunt/toss skill before allowing individual athlete assignment
        if isStuntOrTossSkill(skill) {
            AppLogger.info(
                "SkillViewModel: Cannot assign individual athlete to stunt/toss skill: \(skill.name ?? "Unknown")",
                category: .business)
            return
        }

        Task { [weak self] in
            guard let self else { return }
            await withLoading(
                operation: { [weak self] in
                    guard let self else { throw SkillError.contextUnavailable }
                    return try await self.coreDataService.performInBackgroundAndSave { _ in
                        guard let skillInContext = context.object(with: skill.objectID) as? Skill,
                            let athleteInContext = context.object(with: athlete.objectID)
                                as? Athlete
                        else {
                            return false
                        }

                        // Use Core Data generated methods for relationship management
                        skillInContext.addToAthletes(athleteInContext)

                        return true
                    }
                },
                onSuccess: { [weak self] (_: Bool) in
                    self?.notifyAssignmentChange()
                })
        }
    }

    /// Unassign an athlete from a skill
    func unassignAthlete(
        _ athlete: Athlete, from skill: Skill, context: NSManagedObjectContext
    ) {
        Task { [weak self] in
            guard let self else { return }
            await withLoading(
                operation: { [weak self] in
                    guard let self else { throw SkillError.contextUnavailable }
                    return try await self.coreDataService.performInBackgroundAndSave { _ in
                        guard let skillInContext = context.object(with: skill.objectID) as? Skill,
                            let athleteInContext = context.object(with: athlete.objectID)
                                as? Athlete
                        else {
                            return false
                        }

                        // Use Core Data generated methods for relationship management
                        skillInContext.removeFromAthletes(athleteInContext)

                        return true
                    }
                },
                onSuccess: { [weak self] (_: Bool) in
                    self?.notifyAssignmentChange()
                })
        }
    }

    /// Check if an athlete is assigned to a skill
    func isAthleteAssigned(_ athlete: Athlete, to skill: Skill) -> Bool {
        guard let athletes = skill.athletes as? Set<Athlete> else { return false }
        return athletes.contains(athlete)
    }

    /// Synchronize athletes for a skill (replace existing assignments with new set)
    func syncSkillAthletes(
        _ athletes: [Athlete], for skill: Skill, context: NSManagedObjectContext
    ) {
        if isStuntOrTossSkill(skill) {
            AppLogger.info("SkillViewModel: Cannot sync athletes for stunt/toss skill", category: .business)
            return
        }

        Task { [weak self] in
            guard let self else { return }
            await withLoading(
                operation: { [weak self] in
                    guard let self else { throw SkillError.contextUnavailable }
                    return try await self.coreDataService.performInBackgroundAndSave { bgContext in
                        guard let skillInContext = bgContext.object(with: skill.objectID) as? Skill else {
                            return false
                        }

                        let currentAthletes = skillInContext.athletes as? Set<Athlete> ?? []
                        let targetAthletes = athletes.compactMap {
                            bgContext.object(with: $0.objectID) as? Athlete
                        }
                        let targetSet = Set(targetAthletes)

                        let toAdd = targetSet.subtracting(currentAthletes)
                        let toRemove = currentAthletes.subtracting(targetSet)

                        if !toAdd.isEmpty {
                            skillInContext.addToAthletes(NSSet(set: toAdd))
                        }
                        if !toRemove.isEmpty {
                            skillInContext.removeFromAthletes(NSSet(set: toRemove))
                        }

                        return !toAdd.isEmpty || !toRemove.isEmpty
                    }
                },
                onSuccess: { [weak self] (changed: Bool) in
                    if changed {
                        self?.notifyAssignmentChange()
                    }
                })
        }
    }

    // MARK: - Stunt Group Assignment

    /// Assign a stunt group to a skill
    func assignStuntGroup(
        _ stuntGroup: StuntGroup, to skill: Skill, context: NSManagedObjectContext
    ) {
        Task { [weak self] in
            guard let self else { return }
            await withLoading(
                operation: { [weak self] in
                    guard let self else { throw SkillError.contextUnavailable }
                    return try await self.coreDataService.performInBackgroundAndSave { [weak self] _ in
                        guard let self,
                            let skillInContext = context.object(with: skill.objectID) as? Skill,
                            let stuntGroupInContext = context.object(with: stuntGroup.objectID)
                                as? StuntGroup
                        else {
                            return false
                        }

                        self.skillStuntAssignmentService.assignStuntGroup(
                            stuntGroupInContext, to: skillInContext)
                        return true
                    }
                },
                onSuccess: { [weak self] (_: Bool) in
                    self?.notifyAssignmentChange()
                })
        }
    }

    /// Unassign a stunt group from a skill
    func unassignStuntGroup(
        _ stuntGroup: StuntGroup, from skill: Skill, context: NSManagedObjectContext
    ) {
        Task { [weak self] in
            guard let self else { return }
            await withLoading(
                operation: { [weak self] in
                    guard let self else { throw SkillError.contextUnavailable }
                    return try await self.coreDataService.performInBackgroundAndSave { [weak self] _ in
                        guard let self,
                            let skillInContext = context.object(with: skill.objectID) as? Skill,
                            let stuntGroupInContext = context.object(with: stuntGroup.objectID)
                                as? StuntGroup
                        else {
                            return false
                        }
                        self.skillStuntAssignmentService.unassignStuntGroup(
                            stuntGroupInContext, from: skillInContext)
                        return true
                    }
                },
                onSuccess: { [weak self] (_: Bool) in
                    self?.notifyAssignmentChange()
                })
        }
    }

    /// Check if a stunt group is assigned to a skill
    func isStuntGroupAssigned(_ stuntGroup: StuntGroup, to skill: Skill) -> Bool {
        guard let stuntGroups = skill.stuntGroups as? Set<StuntGroup> else { return false }
        return stuntGroups.contains(stuntGroup)
    }

    // MARK: - Category Assignment

    /// Assign a category to a skill
    func assignCategoryToSkill(_ skill: Skill, category: SkillCategory) {
        Task { [weak self] in
            guard let self else { return }
            await withLoading { [weak self] in
                guard let self else { return }
                try await self.coreDataService.performInBackgroundAndSave { [weak self] _ in
                    guard let self,
                        let skillInContext = self.context.object(with: skill.objectID) as? Skill,
                        let categoryInContext = self.context.object(with: category.objectID)
                            as? SkillCategory
                    else {
                        return ()
                    }
                    skillInContext.category = categoryInContext
                    return ()
                }
            }
        }
    }

    /// Add a category to a routine
    func addCategoryToRoutine(_ category: SkillCategory, routine: Routine) {
        Task { [weak self] in
            guard let self else { return }
            await withLoading { [weak self] in
                guard let self else { return }
                try await self.coreDataService.performInBackgroundAndSave { [weak self] _ in
                    guard let self,
                        let routineInContext = self.context.object(with: routine.objectID)
                            as? Routine,
                        let categoryInContext = self.context.object(with: category.objectID)
                            as? SkillCategory
                    else {
                        return ()
                    }
                    routineInContext.addToCategories(categoryInContext)
                    return ()
                }
            }
        }
    }

    /// Add a category to a section
    func addCategoryToSection(_ category: SkillCategory, section: Section) {
        Task { [weak self] in
            guard let self else { return }
            await withLoading { [weak self] in
                guard let self else { return }
                try await self.coreDataService.performInBackgroundAndSave { [weak self] _ in
                    guard let self,
                        let sectionInContext = self.context.object(with: section.objectID)
                            as? Section,
                        let categoryInContext = self.context.object(with: category.objectID)
                            as? SkillCategory
                    else {
                        return ()
                    }
                    sectionInContext.addToCategories(categoryInContext)
                    return ()
                }
            }
        }
    }

    /// Assign stunt groups to all stunt/toss skills in a routine
    func assignStuntGroupsToRoutine(_ routine: Routine) async {
        await withLoading { [weak self] in
            guard let self else { return }
            try await self.coreDataService.performInBackgroundAndSave { [weak self] _ in
                guard let self,
                    let routineInContext = self.context.object(with: routine.objectID) as? Routine
                else { return () }
                let skillService = SkillManagementService(context: self.context)
                skillService.assignStuntGroupsToExistingSkills(in: routineInContext)
                skillService.ensureOneSkillPerGroup(in: routineInContext)
                return ()
            }
        }
    }

    // MARK: - Assignment Notifications

    /// Posts a notification when skill assignments change
    func notifyAssignmentChange() {
        // Since SkillViewModel is @MainActor, we're already on the main thread
        NotificationCenter.default.post(name: .skillAssignmentChanged, object: nil)
    }
}
