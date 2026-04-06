//
//  RoutineScriptToCoreDataMapper.swift
//  CheerCenter
//
//  Created by Ian Richardson on 2026-01-20.
//

import CoreData
import Foundation

/// Maps routine script data to Core Data entities.
/// Handles syncing sections, skills, and difficulty categories from the view model to Core Data.
@MainActor
final class RoutineScriptToCoreDataMapper {
    // MARK: - Core Data Entity Name Constants
    private enum EntityName {
        static let category = "SkillCategory"
    }

    private enum AttributeName {
        static let name = "name"
    }

    // MARK: - Ensure Routine Exists

    func ensureRoutineExists(for team: Team, in context: NSManagedObjectContext) -> Routine {
        if let existingRoutine = team.routine,
            let routineInContext = try? context.existingObject(with: existingRoutine.objectID)
                as? Routine {
            return routineInContext
        }

        // Create a new routine if none exists or if existing one couldn't be fetched
        let newRoutine = Routine(context: context)
        newRoutine.id = UUID()
        newRoutine.createdDate = Date()
        newRoutine.team = team
        return newRoutine
    }

    // MARK: - Sync Sections

    func syncSectionsToRoutine(
        routine: Routine, sections: [RoutineScriptSection], context: NSManagedObjectContext
    ) -> [String: Section] {
        // Fetch existing sections in this context
        var sectionMap: [String: Section] = [:]
        if let existingSections = routine.sections as? Set<Section> {
            for section in existingSections {
                if let name = section.name,
                    let sectionInContext = try? context.existingObject(with: section.objectID)
                        as? Section {
                    sectionMap[name] = sectionInContext
                }
            }
        }

        // Create or update sections
        for (index, scriptSection) in sections.enumerated() {
            let sectionOrder = Int16(index + 1)
            let sectionName = scriptSection.title.trimmingCharacters(in: .whitespacesAndNewlines)

            guard !sectionName.isEmpty else { continue }

            let section =
                sectionMap[sectionName]
                ?? {
                    let newSection = Section(context: context)
                    newSection.id = UUID()
                    newSection.name = sectionName
                    newSection.routine = routine
                    newSection.order = sectionOrder
                    sectionMap[sectionName] = newSection
                    return newSection
                }()
            section.order = sectionOrder
        }

        // Update existing skills to reference their sections
        if let skills = routine.skills as? Set<Skill> {
            for skill in skills {
                guard
                    let skillInContext = try? context.existingObject(with: skill.objectID) as? Skill
                else { continue }

                if let sectionName = skillInContext.sectionName?.trimmingCharacters(
                    in: .whitespacesAndNewlines),
                    !sectionName.isEmpty,
                    let section = sectionMap[sectionName] {
                    skillInContext.sectionOrder = section.order
                    skillInContext.section = section
                }
            }
        }

        return sectionMap
    }

    // MARK: - Sync Difficulty Categories to Skills

    func syncDifficultyCategoriesToSkills(
        routine: Routine, team: Team, categories: [RoutineDifficultyCategoryPlan],
        sections: [RoutineScriptSection], sectionMap: [String: Section],
        context: NSManagedObjectContext
    ) {
        // Fetch existing skills and categories
        let existingSkills = fetchExistingSkills(for: routine, in: context)
        let categoryMap = fetchCategoriesMap(for: categories, in: context)

        // Group skills by definitionId (preferred) or fallback to name|category key
        let existingSkillsById = Dictionary(grouping: existingSkills) { skill in
            skill.definitionId
        }

        // Also keep key-based map for legacy fallback/migration support
        let existingSkillsByKey = groupSkillsByKey(existingSkills)

        var unmatchedSkills: Set<Skill> = Set(existingSkills)
        var matchedSkillsById: [UUID: [Skill]] = [:]

        // 1. Process Skill Groups (Stunts, Tosses, etc.)
        for categoryPlan in categories {
            let categoryName = categoryPlan.type.displayName

            for skillGroup in categoryPlan.skillGroups where !skillGroup.skillName.isEmpty {
                var matched: [Skill] = []

                // Try to match by definitionId first (Robust Identity)
                if let definitionId = skillGroup.definitionId,
                    let candidates = existingSkillsById[definitionId] {
                    matched = candidates
                }
                // Fallback to name-based matching (Legacy Support)
                else {
                    let skillKey = "\(skillGroup.skillName)|\(categoryName)"
                    if let candidates = existingSkillsByKey[skillKey] {
                        matched = candidates
                    }
                }

                // Track matched skills and remove from unmatched set
                if let definitionId = skillGroup.definitionId {
                    matchedSkillsById[definitionId] = matched
                }

                for skill in matched {
                    unmatchedSkills.remove(skill)

                    // Update skill properties if they changed (Rename/Move)
                    if skill.name != skillGroup.skillName {
                        skill.name = skillGroup.skillName
                    }
                    // Ensure definitionId is set if it was missing (Migration on the fly)
                    if skill.definitionId == nil {
                        skill.definitionId = skillGroup.definitionId
                    }
                }

                // Handle Quantity Adjustments (Create/Delete instances)
                let currentCount = matched.count
                let targetCount = skillGroup.participantCount

                if currentCount < targetCount {
                    // Create needed instances
                    let needed = targetCount - currentCount
                    let category = categoryMap[categoryName]
                    createSkills(
                        count: needed,
                        name: skillGroup.skillName,
                        definitionId: skillGroup.definitionId,
                        category: category,
                        routine: routine,
                        teamLevel: Int(team.level),
                        sections: sections,
                        sectionMap: sectionMap,
                        context: context
                    )
                } else if currentCount > targetCount {
                    // Remove excess instances
                    let excess = currentCount - targetCount
                    for i in 0..<excess {
                        let skillToDelete = matched[i]
                        context.delete(skillToDelete)
                        unmatchedSkills.remove(skillToDelete)  // Ensure we don't double delete
                    }
                }
            }

            // 2. Process Skill Slots (Tumbling, etc.)
            for slot in categoryPlan.skillSlots where !slot.skillName.isEmpty {
                let skillKey = "\(slot.skillName)|\(categoryName)"
                var matched: [Skill] = []

                // Simple name based matching for slots as they are individual entries usually
                if let candidates = existingSkillsByKey[skillKey], !candidates.isEmpty {
                    if let candidate = unmatchedSkills.first(where: {
                        $0.name == slot.skillName && $0.category?.name == categoryName
                    }) {
                        matched = [candidate]
                        unmatchedSkills.remove(candidate)
                    }
                }

                if matched.isEmpty {
                    let category = categoryMap[categoryName]
                    createSkills(
                        count: 1,
                        name: slot.skillName,
                        definitionId: UUID(),  // Slots might need their own ID persistence strategy later
                        category: category,
                        routine: routine,
                        teamLevel: Int(team.level),
                        sections: sections,
                        sectionMap: sectionMap,
                        context: context
                    )
                }
            }
        }

        // Remove completely unmatched skills (Deleted from UI)
        removeUnmatchedSkills(unmatchedSkills, in: context)
    }

    // MARK: - Helper Functions

    private func fetchExistingSkills(for routine: Routine, in context: NSManagedObjectContext)
        -> [Skill] {
        (routine.skills as? Set<Skill> ?? []).compactMap { skill -> Skill? in
            try? context.existingObject(with: skill.objectID) as? Skill
        }
    }

    private func fetchCategoriesMap(
        for categories: [RoutineDifficultyCategoryPlan], in context: NSManagedObjectContext
    ) -> [String: SkillCategory] {
        let allSkillCategoryNames = categories.map { $0.type.displayName }
        let categoryRequest = NSFetchRequest<SkillCategory>(entityName: EntityName.category)
        categoryRequest.predicate = NSPredicate(
            format: "\(AttributeName.name) IN %@", allSkillCategoryNames)
        let allCategories = (try? context.fetch(categoryRequest)) ?? []
        return Dictionary(
            allCategories.compactMap { category -> (String, SkillCategory)? in
                guard let name = category.name else {
                    return nil
                }
                return (name, category)
            }) { first, _ in first }
    }

    private func groupSkillsByKey(_ skills: [Skill]) -> [String: [Skill]] {
        var existingSkillsByKey: [String: [Skill]] = [:]

        for skill in skills {
            let skillKey = "\(skill.name ?? "")|\(skill.category?.name ?? "")"
            existingSkillsByKey[skillKey, default: []].append(skill)
        }

        return existingSkillsByKey
    }

    private func removeUnmatchedSkills(
        _ unmatchedSkills: Set<Skill>, in context: NSManagedObjectContext
    ) {
        for unmatchedSkill in unmatchedSkills {
            context.delete(unmatchedSkill)
        }
    }

    private func createSkills(
        count: Int,
        name: String,
        definitionId: UUID?,
        category: SkillCategory?,
        routine: Routine,
        teamLevel: Int,
        sections: [RoutineScriptSection],
        sectionMap: [String: Section],
        context: NSManagedObjectContext
    ) {
        guard count > 0 else { return }

        // Snapshot current utilization to guide distribution
        // Map: SectionName -> Count of skills in this category
        var sectionUtilization = calculateSectionUtilization(
            for: category?.name,
            sections: sections,
            sectionMap: sectionMap
        )

        let categoryName = category?.name ?? ""
        let totalPlanned = sections.reduce(0) { $0 + ($1.counts[categoryName] ?? 0) }

        for _ in 0..<count {
            var targetSection: RoutineScriptSection?

            // Strategy 1: Planner Fulfillment
            // Find sections where Planned > Current
            // We verify the plan actually wants this category
            let plannerCandidates = sections.filter { section in
                let planned = section.counts[categoryName] ?? 0
                let current = sectionUtilization[section.title] ?? 0
                return planned > current
            }

            if !plannerCandidates.isEmpty {
                // Pick one randomly to spread load among valid options
                targetSection = plannerCandidates.randomElement()
            } else if totalPlanned > 0 {
                // If the user has an explicit plan and we've filled it, stop creating skills.
                // We do NOT want to overflow the user's plan with random extra skills.
                break
            }

            // Strategy 2: Heuristic / Name Match (Only if NO plan exists)
            // If we are here, it means totalPlanned == 0 (otherwise we would have broken above)
            if targetSection == nil, !categoryName.isEmpty {
                let heuristicCandidates = sections.filter { section in
                    section.title.localizedCaseInsensitiveContains(categoryName)
                }
                if !heuristicCandidates.isEmpty {
                    targetSection = heuristicCandidates.randomElement()
                }
            }

            // Strategy 3: Fallback (Random Distribution)
            if targetSection == nil, !sections.isEmpty {
                targetSection = sections.randomElement()
            }

            createSkill(
                name: name,
                definitionId: definitionId,
                routine: routine,
                teamLevel: teamLevel,
                category: category,
                section: targetSection,
                sectionMap: sectionMap,
                context: context
            )

            // Update utilization tracker so subsequent iterations respect the new state
            if let assignedSectionName = targetSection?.title {
                sectionUtilization[assignedSectionName, default: 0] += 1
            }
        }
    }

    private func calculateSectionUtilization(
        for categoryName: String?,
        sections: [RoutineScriptSection],
        sectionMap: [String: Section]
    ) -> [String: Int] {
        guard let categoryName = categoryName, !categoryName.isEmpty else { return [:] }

        var utilization: [String: Int] = [:]

        // Initialize with 0 for all known sections
        for section in sections {
            utilization[section.title] = 0
        }

        // Count existing skills in Core Data sections
        for (name, sectionEntity) in sectionMap {
            guard let skills = sectionEntity.skills as? Set<Skill> else { continue }
            var count = 0
            for skill in skills where skill.category?.name == categoryName {
                count += 1
            }
            utilization[name] = count
        }

        return utilization
    }

    private func createSkill(
        name: String,
        definitionId: UUID?,
        routine: Routine,
        teamLevel: Int,
        category: SkillCategory?,
        section: RoutineScriptSection?,
        sectionMap: [String: Section],
        context: NSManagedObjectContext
    ) {
        guard !name.isEmpty else { return }

        let skill = Skill(context: context)
        skill.id = UUID()
        skill.definitionId = definitionId
        skill.name = name
        skill.difficulty = "Level \(teamLevel)"
        skill.routine = routine
        skill.isSequence = false
        skill.isSpecialized = false

        // Use the provided section or default to "Section 1"
        let sectionName = section?.title ?? "Section 1"
        skill.sectionName = sectionName

        // Link to section if it exists in the map
        if let sectionEntity = sectionMap[sectionName] {
            skill.section = sectionEntity
            skill.sectionOrder = sectionEntity.order
        } else {
            // Fallback: use section order based on position in sections array
            skill.sectionOrder = 1
        }

        // Set category if provided
        if let category = category {
            skill.category = category
        }
    }
}
