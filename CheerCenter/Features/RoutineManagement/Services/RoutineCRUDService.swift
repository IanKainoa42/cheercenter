
import CoreData
import Foundation

/// Service responsible for routine CRUD operations.
@MainActor
class RoutineCRUDService {
    private let context: NSManagedObjectContext

    init(context: NSManagedObjectContext) {
        self.context = context
    }

    /// Creates a new routine for a given team with optional initial sections.
    /// - Parameters:
    ///   - team: The team to create the routine for.
    ///   - initialSections: Optional set of section names to create sections for in the routine.
    /// - Throws: An error if the routine creation or save fails.
    func createRoutine(for team: Team, initialSections: Set<String> = []) async throws {
        let coreDataService = BaseCoreDataService(context: context)
        try await coreDataService.performInBackgroundAndSave { backgroundContext in
            let teamInContext = backgroundContext.object(with: team.objectID) as? Team
            let routine = Routine(context: backgroundContext)
            routine.id = UUID()
            routine.name = "\(team.name ?? "New") Routine"
            routine.team = teamInContext
            
            // Create sections if provided
            if !initialSections.isEmpty {
                for sectionName in initialSections {
                    let section = Section(context: backgroundContext)
                    section.id = UUID()
                    section.name = sectionName
                    section.routine = routine
                }
            }
        }
    }
}
