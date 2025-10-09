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
        // Validate input parameters
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw DataServiceError.invalidParameter("Team name cannot be empty")
        }
        
        guard level >= 1 && level <= 7 else {
            throw DataServiceError.invalidParameter("Team level must be between 1 and 7")
        }
        
        let team = Team(context: context)
        team.id = UUID()
        team.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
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
        // Validate input parameters
        if let name = name {
            guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw DataServiceError.invalidParameter("Team name cannot be empty")
            }
            team.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        
        if let level = level {
            guard level >= 1 && level <= 7 else {
                throw DataServiceError.invalidParameter("Team level must be between 1 and 7")
            }
            team.level = level
        }
        
        if let division = division {
            team.division = division.isEmpty ? nil : division
        }
        
        // Ensure required fields are set for existing teams
        if team.createdDate == nil {
            team.createdDate = Date()
        }
        
        try save()
    }
    
    func deleteTeam(_ team: Team) throws {
        context.delete(team)
        try save()
    }
    
    func addAthlete(to team: Team, name: String) throws -> Athlete {
        // Validate input parameters
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw DataServiceError.invalidParameter("Athlete name cannot be empty")
        }
        
        guard team.managedObjectContext == context else {
            throw DataServiceError.invalidParameter("Team must be in the same context")
        }
        
        let athlete = Athlete(context: context)
        athlete.id = UUID()
        athlete.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        athlete.team = team
        
        try save()
        return athlete
    }
    
    func removeAthlete(_ athlete: Athlete, from team: Team) throws {
        context.delete(athlete)
        try save()
    }
}
