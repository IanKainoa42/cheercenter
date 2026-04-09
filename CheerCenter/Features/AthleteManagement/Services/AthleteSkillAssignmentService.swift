import CoreData
import Foundation
import SwiftUI

/// Service responsible for managing athlete skill assignments and statistics
@MainActor
class AthleteSkillAssignmentService: ObservableObject {
    @Published var athleteSkillAssignments: [UUID: [SkillAssignment]] = [:]
    @Published var athleteGroupedSkills: [UUID: [EnhancedAthleteSkillSection]] = [:]

    private var team: Team?
    private let context: NSManagedObjectContext

    init(context: NSManagedObjectContext) {
        self.context = context
    }

    // Convenience initializer for production use (avoids triggering PersistenceController during tests)
    convenience init() {
        // Only access PersistenceController.shared when not in test mode
        if TestConfig.kIsRunningTests {
            AppLogger.coreData(
                "AthleteSkillAssignmentService convenience init used during tests.", level: .warning
            )
        }
        self.init(context: PersistenceController.shared.container.viewContext)
    }

    func setTeam(_ team: Team) {
        self.team = team
        loadAthleteSkillAssignments()
    }

    /// Safely retrieves the persistent store coordinator from the main actor context
    private func getCoordinator() async -> NSPersistentStoreCoordinator? {
        await MainActor.run { context.persistentStoreCoordinator }
    }

    func loadAthleteSkillAssignments() {
        guard let team = team else { return }

        Task { [weak self] in
            guard let self = self else { return }
            // Create background context from same coordinator as service's context for test isolation
            guard let coordinator = await getCoordinator() else {
                return
            }

            let backgroundContext = NSManagedObjectContext(
                concurrencyType: .privateQueueConcurrencyType)
            backgroundContext.persistentStoreCoordinator = coordinator
            backgroundContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy

            let teamObjectID = team.objectID

            let (assignments, groupedAssignments) = await withCheckedContinuation {
                (
                    continuation: CheckedContinuation<
                        (
                            [UUID: [SkillAssignment]],
                            [UUID: [EnhancedAthleteSkillSection]]
                        ), Never
                    >
                ) in
                backgroundContext.perform {
                    let teamInContext = backgroundContext.object(with: teamObjectID) as? Team
                    guard let athletes = teamInContext?.athletes?.allObjects as? [Athlete] else {
                        continuation.resume(returning: ([:], [:]))
                        return
                    }

                    var assignments: [UUID: [SkillAssignment]] = [:]
                    var groupedAssignments: [UUID: [EnhancedAthleteSkillSection]] = [:]

                    for athlete in athletes {
                        guard let athleteId = athlete.id else { continue }
                        let athleteSkills = athlete.skills?.allObjects as? [Skill] ?? []

                        let skillAssignments = athleteSkills.compactMap {
                            skill -> SkillAssignment? in
                            guard let skillId = skill.id,
                                let skillName = skill.name,
                                let sectionName = skill.sectionName
                            else { return nil }

                            return SkillAssignment(
                                skillId: skillId,
                                skillName: skillName,
                                sectionName: sectionName,
                                sectionOrder: skill.sectionOrder,
                                difficulty: skill.difficulty ?? "Unknown",
                                isSequence: skill.isSequence
                            )
                        }.sorted { $0.sectionOrder < $1.sectionOrder }

                        assignments[athleteId] = skillAssignments

                        let grouped = Dictionary(grouping: skillAssignments) { $0.sectionName }
                        let groupedSkills = grouped.map { sectionName, skills in
                            EnhancedAthleteSkillSection(
                                sectionName: sectionName,
                                skills: skills.sorted { $0.sectionOrder < $1.sectionOrder }
                            )
                        }.sorted { $0.sectionName < $1.sectionName }

                        groupedAssignments[athleteId] = groupedSkills
                    }

                    continuation.resume(returning: (assignments, groupedAssignments))
                }
            }

            await MainActor.run {
                self.athleteSkillAssignments = assignments
                self.athleteGroupedSkills = groupedAssignments
            }
        }
    }

    func getGroupedSkillAssignments(for athleteId: UUID) -> [EnhancedAthleteSkillSection] {
        athleteGroupedSkills[athleteId] ?? []
    }

    func getSkillAssignments(for athlete: Athlete) -> [SkillAssignment] {
        guard let athleteId = athlete.id else { return [] }
        return getSkillAssignments(for: athleteId)
    }

    func getSkillAssignments(for athleteId: UUID) -> [SkillAssignment] {
        athleteSkillAssignments[athleteId] ?? []
    }

    func getSkillAssignmentStats(for athlete: Athlete) -> AthleteSkillStats {
        let assignments = getSkillAssignments(for: athlete)
        return AthleteAnalyticsCalculator.getSkillAssignmentStats(assignments: assignments)
    }

    func getSkillsForCategory(_ category: SkillCategory, for athlete: Athlete) -> [Skill] {
        guard let skills = athlete.skills?.allObjects as? [Skill] else { return [] }
        return skills.filter { skill in
            skill.category?.objectID == category.objectID
        }
    }

    func getCategoriesForAthlete(_ athlete: Athlete) -> [SkillCategory] {
        guard let skills = athlete.skills?.allObjects as? [Skill] else { return [] }
        let categories = skills.compactMap { $0.category }
        // ⚡ Bolt: Removed redundant Array wrapper around Set.
        // Set inherently supports map operations directly returning an Array, skipping intermediate memory allocations.
        let uniqueCategories = Set(categories.lazy.map { $0.objectID })
            .compactMap { objectID in
                categories.first { $0.objectID == objectID }
            }
        return uniqueCategories
    }

    func getSkillCountByCategory(for athlete: Athlete) -> [String: Int] {
        guard let skills = athlete.skills?.allObjects as? [Skill] else { return [:] }

        var categoryCounts: [String: Int] = [:]
        for skill in skills {
            if let category = skill.category,
                let categoryName = category.value(forKey: "name") as? String
            {
                categoryCounts[categoryName, default: 0] += 1
            }
        }
        return categoryCounts
    }

    func getAllCategories() -> [SkillCategory] {
        SkillCategoryService.shared.getAllCategories()
    }

    func getWorkloadIntensity(for athlete: Athlete) -> Double {
        let assignments = getSkillAssignments(for: athlete)
        return AthleteAnalyticsCalculator.getWorkloadIntensity(assignments: assignments)
    }

    // MARK: - Private Helpers

    private func performCoreDataOperation<T>(
        operation: @escaping (NSManagedObjectContext) throws -> T
    ) async throws -> T {
        // Use the context from the service instead of accessing PersistenceController directly
        // This prevents Core Data model conflicts during tests
        try operation(context)
    }
}
