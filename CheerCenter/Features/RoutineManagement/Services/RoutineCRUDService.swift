//
//  RoutineCRUDService.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/27/25.
//

import CoreData
import Foundation

/// Service responsible for routine creation operations.
/// Note: Routine updates are handled directly via Core Data managed objects rather than through service methods.
@MainActor
class RoutineCRUDService {
    private let context: NSManagedObjectContext

    init(context: NSManagedObjectContext) {
        self.context = context
    }

    /// Creates a new routine for a given team with Section 1 automatically created.
    /// - Parameters:
    ///   - team: The team to create the routine for.
    ///   - initialSections: Optional set of additional section names to create (Section 1 is always created).
    /// - Throws: An error if the routine creation or save fails.
    func createRoutine(for team: Team, initialSections: Set<String> = []) async throws {
        let coreDataService = BaseCoreDataService(context: context)
        try await coreDataService.performInBackgroundAndSave { backgroundContext in
            guard let teamInContext = backgroundContext.object(with: team.objectID) as? Team else {
                throw NSError(
                    domain: "RoutineCRUDService",
                    code: -1,
                    userInfo: [NSLocalizedDescriptionKey: "Failed to fetch team in background context"]
                )
            }
            
            let routine = Routine(context: backgroundContext)
            routine.id = UUID()
            routine.createdDate = Date()
            routine.team = teamInContext
            
            // Always create Section 1
            let section1 = Section(context: backgroundContext)
            section1.id = UUID()
            section1.name = "Section 1"
            section1.order = 1
            section1.routine = routine
            
            // Create additional sections if provided
            var nextOrder: Int16 = 2
            for sectionName in initialSections.sorted() {
                let section = Section(context: backgroundContext)
                section.id = UUID()
                section.name = sectionName
                section.order = nextOrder
                section.routine = routine
                nextOrder += 1
            }
        }
    }
}
