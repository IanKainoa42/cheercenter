import CheerRulesKit
import CoreData
import Foundation

class RunThruService: BaseCoreDataService {

    func createRunThru(for team: Team) async throws -> RunThru {
        let runThru: RunThru = try createEntity(entityName: "RunThru") { entity in
            entity.id = UUID()
            entity.date = Date()
            entity.team = team
        }
        try saveContext()
        return runThru
    }

    func addMistake(
        to runThru: RunThru,
        type: PerformanceStatus,
        sectionName: String,
        skillName: String,
        groupName: String?,
        athleteName: String?
    ) async throws {
        let mistake: RunThruMistake = try createEntity(entityName: "RunThruMistake") { entity in
            entity.id = UUID()
            entity.mistakeType = type.rawValue
            entity.sectionName = sectionName
            entity.skillName = skillName
            entity.groupName = groupName
            entity.athleteName = athleteName
            entity.timestamp = Date()
            entity.runThru = runThru
        }
        _ = mistake
        try saveContext()
    }

    func fetchRunThrus(for team: Team, limit: Int) async throws -> [RunThru] {
        let request = NSFetchRequest<RunThru>(entityName: "RunThru")
        request.predicate = NSPredicate(format: "team == %@", team)
        request.sortDescriptors = [NSSortDescriptor(key: "date", ascending: false)]
        request.fetchLimit = limit
        return try context.fetch(request)
    }
}
