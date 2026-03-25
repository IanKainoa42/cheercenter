//
//  RoutineScriptFromCoreDataMapper.swift
//  CheerCenter
//
//  Created by Ian Richardson on 2026-01-20.
//

import CheerRulesKit
import CoreData
import Foundation

/// Maps Core Data entities to routine script data.
/// Handles fetching skills from Core Data and building section/category structures for the view model.
@MainActor
final class RoutineScriptFromCoreDataMapper {
    // MARK: - Core Data Entity Name Constants
    private enum EntityName {
        static let skill = "Skill"
    }

    private static let skillGroupCategoryTypes: Set<RoutineDifficultyCategoryType> = [
        .stunts, .tosses, .pyramid, .standingTumbling, .runningTumbling, .jumps,
    ]

    private let team: Team
    private let mainContext: NSManagedObjectContext

    init(team: Team, mainContext: NSManagedObjectContext) {
        self.team = team
        self.mainContext = mainContext
    }

    // MARK: - Fetch Skill Data

    func fetchSkillData(using coreDataService: BaseCoreDataService) async throws -> [Skill] {
        // Use the injected main context instead of guessing at runtime
        let service = BaseCoreDataService(context: mainContext)

        // Fetch skill object IDs in a background context to avoid crossing contexts with managed objects
        // swiftlint:disable:next nsmanagedobjectid
        let skillObjectIDs: [NSManagedObjectID] = try await service.performInBackground {
            // swiftlint:disable:next nsmanagedobjectid
            [weak self] (backgroundContext: NSManagedObjectContext) -> [NSManagedObjectID] in
            guard let self = self,
                let teamInContext = try? backgroundContext.existingObject(with: self.team.objectID)
                    as? Team,
                let routine = teamInContext.routine
            else { return [] }

            let request = NSFetchRequest<Skill>(entityName: EntityName.skill)
            request.predicate = NSPredicate(format: "routine == %@", routine)
            request.returnsObjectsAsFaults = false

            let fetched = try backgroundContext.fetch(request)
            return fetched.map { $0.objectID }
        }

        // Transfer to main context using object IDs
        // Note: This method is already @MainActor isolated, so we can use mainContext directly
        return skillObjectIDs.compactMap { try? mainContext.existingObject(with: $0) as? Skill }
    }

    // MARK: - Process Skill Data

    func processSkillData(_ skills: [Skill]) -> (
        [RoutineScriptSection], [RoutineDifficultyCategoryPlan]
    ) {
        let updatedSections = buildSectionsFromSkills(skills)
        let updatedCategories = buildCategoriesFromSkills(skills)
        return (updatedSections, updatedCategories)
    }

    // MARK: - Build Sections from Skills

    func buildSectionsFromSkills(_ skills: [Skill]) -> [RoutineScriptSection] {
        let sectionsByOrder = Dictionary(grouping: skills) { $0.sectionOrder }
        return sectionsByOrder.keys.sorted().compactMap { order in
            guard let sectionSkills = sectionsByOrder[order] else { return nil }
            let sectionName = sectionSkills.first?.sectionName ?? "Section \(order)"
            var counts: [String: Int] = [:]
            for skill in sectionSkills {
                if let categoryName = skill.category?.name {
                    counts[categoryName, default: 0] += 1
                }
            }
            return RoutineScriptSection(title: sectionName, counts: counts)
        }
    }

    // MARK: - Build Categories from Skills

    func buildCategoriesFromSkills(_ skills: [Skill])
        -> [RoutineDifficultyCategoryPlan] {
        // Group skills by their mapped category type
        let skillsByCategory = Dictionary(
            grouping: skills) { skill -> RoutineDifficultyCategoryType? in
                skill.derivedCategoryType
        }

        return UnitedDifficultyTemplate.defaultCategories().map { categoryPlan in
            var mutablePlan = categoryPlan
            let categorySkills = skillsByCategory[categoryPlan.type] ?? []

            if Self.skillGroupCategoryTypes.contains(categoryPlan.type) {
                mutablePlan.skillGroups = buildSkillGroups(
                    from: categorySkills,
                    categoryType: categoryPlan.type,
                    minEntries: getMinEntries(for: categoryPlan.type)
                )

                // Auto-populate participation driver if applicable
                if mutablePlan.participationDriver != nil {
                    // Find skill with max participation
                    if let maxSkill = mutablePlan.skillGroups.max(by: {
                        $0.participantCount < $1.participantCount
                    }),
                        maxSkill.participantCount > 0 {
                        let athleteCount = self.team.effectiveAthleteCount
                        if let rubricRow = UnitedBuildingRubric.row(forAthleteCount: athleteCount) {
                            let maxRequired = rubricRow.maxGroups
                            if maxSkill.participantCount >= maxRequired {
                                mutablePlan.participationDriver?.skillName = maxSkill.skillName
                            }
                        }
                    }
                }
            }
            return mutablePlan
        }
    }

    // MARK: - Build Skill Groups

    private func buildSkillGroups(
        from skills: [Skill], categoryType: RoutineDifficultyCategoryType, minEntries: Int
    ) -> [SkillGroupEntry] {
        // Prefer grouping by definitionId if available, fall back to name for legacy data
        let groupedSkills = Dictionary(
            grouping: skills) { skill in
                // If we have a definition ID, use its UUID string as key, otherwise use name
                if let defId = skill.definitionId {
                    return defId.uuidString
                }
                return skill.name ?? ""
        }

        let skillGroups = groupedSkills.mapValues {
            skills -> (groupCount: Int, unassignedCount: Int, name: String, definitionId: UUID?) in
            let assignedCount = skills.reduce(0) { total, skill in
                total + skill.participationCount(for: categoryType)
            }
            let instanceCount = skills.count
            let groupCount = max(assignedCount, instanceCount)
            let unassignedCount = skills.filter { skill in
                skill.participationCount(for: categoryType) == 0
            }.count

            // Use name/id from first skill in group
            let representative = skills.first
            let name = representative?.name ?? ""
            let defId = representative?.definitionId

            return (groupCount, unassignedCount, name, defId)
        }

        var groupEntries =
            skillGroups
            .filter { key, _ in !key.isEmpty }
            .map { _, value in
                SkillGroupEntry(
                    id: UUID(),  // View Model Entry ID (ephemeral)
                    definitionId: value.definitionId,
                    skillName: value.name,
                    participantCount: value.groupCount,
                    unassignedCount: value.unassignedCount
                )
            }
            .sorted { $0.skillName < $1.skillName }

        while groupEntries.count < minEntries {
            groupEntries.append(
                SkillGroupEntry(skillName: "", participantCount: 0, unassignedCount: 0))
        }

        return groupEntries
    }

    // MARK: - Helper Functions

    private func getMinEntries(for categoryType: RoutineDifficultyCategoryType) -> Int {
        // Inline the min entries logic to avoid CheerRulesKit.SkillCategory name collision
        switch categoryType {
        case .stunts, .pyramid:
            return 4
        case .tosses, .standingTumbling, .runningTumbling, .jumps:
            return 2
        }
    }
}
