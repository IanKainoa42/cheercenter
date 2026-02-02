import CoreData
import Foundation

/// Service responsible for migrating legacy skills to use direct UUID definition identity.
/// This was extracted from RoutineScriptSyncService to reduce complexity.
struct LegacyIdentityMigrationService {
    private enum EntityName {
        static let skill = "Skill"
    }

    /// Perform one-time migration to ensure skills have definition IDs
    static func performMigration(for team: Team, coreDataService: BaseCoreDataService) {
        // swiftlint:disable:next weak_self_async
        Task {
            do {
                try await coreDataService.performInBackgroundAndSave {
                    (context: NSManagedObjectContext) in
                    // Fetch team in background context
                    guard
                        let teamInContext = try context.existingObject(with: team.objectID)
                            as? Team,
                        let routine = teamInContext.routine
                    else { return }

                    // Fetch all skills for the team's routine with nil definitionId
                    let request = NSFetchRequest<Skill>(entityName: EntityName.skill)
                    request.predicate = NSPredicate(
                        format: "routine == %@ AND definitionId == nil", routine)
                    let skills = try context.fetch(request)

                    guard !skills.isEmpty else { return }

                    // Group by name + category (legacy identity)
                    let groupedSkills = Dictionary(
                        grouping: skills) { skill -> String in
                            "\(skill.name ?? "")|\(skill.category?.name ?? "")"
                    }

                    // Assign new definition UUID to each group
                    for (_, group) in groupedSkills {
                        let newDefinitionId = UUID()
                        for skill in group {
                            skill.definitionId = newDefinitionId
                        }
                    }
                }
            } catch {
                CoreDataErrorLogger.log(error, context: "Identity Migration")
            }
        }
    }
}
