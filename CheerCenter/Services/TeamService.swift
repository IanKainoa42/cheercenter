//
//  TeamService.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation

/// Concrete implementation of TeamServiceProtocol
/// Provides team management functionality with proper error handling and Core Data integration
final class TeamService: TeamServiceProtocol {
    let context: NSManagedObjectContext
    
    init(context: NSManagedObjectContext) {
        self.context = context
    }
    
    // MARK: - DataServiceProtocol Implementation
    
    func save() throws {
        guard context.hasChanges else { return }
        try context.save()
    }
    
    func rollback() {
        context.rollback()
    }
    
    func refresh<T: NSManagedObject>(_ object: T) {
        context.refresh(object, mergeChanges: false)
    }
    
    // MARK: - TeamServiceProtocol Implementation
    
    func createTeam(name: String, level: Int16, division: String?) throws -> Team {
        let team = Team(context: context)
        team.id = UUID()
        team.name = name
        team.level = level
        team.division = division
        team.createdDate = Date()
        
        try save()
        return team
    }
    
    func fetchTeams() throws -> [Team] {
        let request: NSFetchRequest<Team> = Team.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \Team.name, ascending: true)]
        return try context.fetch(request)
    }
    
    func updateTeam(_ team: Team, name: String?, level: Int16?, division: String?) throws {
        if let name = name {
            team.name = name
        }
        if let level = level {
            team.level = level
        }
        if let division = division {
            team.division = division
        }
        
        try save()
    }
    
    func deleteTeam(_ team: Team) throws {
        context.delete(team)
        try save()
    }
    
    func addAthlete(to team: Team, name: String) throws -> Athlete {
        let athlete = Athlete(context: context)
        athlete.id = UUID()
        athlete.name = name
        athlete.team = team
        
        try save()
        return athlete
    }
    
    func removeAthlete(_ athlete: Athlete, from team: Team) throws {
        context.delete(athlete)
        try save()
    }
}
