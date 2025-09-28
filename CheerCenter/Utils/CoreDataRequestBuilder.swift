import Foundation
import CoreData
import SwiftUI

/// Generic Core Data fetch request builder that consolidates all fetch request creation patterns
/// Provides consistent, optimized fetch requests across the entire app
struct CoreDataRequestBuilder {
    
    // MARK: - Generic Builder
    
    /// Creates an optimized NSFetchRequest with consistent defaults
    /// - Parameters:
    ///   - entityName: The Core Data entity name
    ///   - predicate: Optional predicate for filtering
    ///   - sortDescriptors: Array of sort descriptors
    ///   - fetchLimit: Maximum number of results (0 = no limit)
    ///   - relationshipKeyPathsForPrefetching: Key paths to prefetch relationships
    ///   - returnsObjectsAsFaults: Whether to return objects as faults (default: false for performance)
    /// - Returns: Configured NSFetchRequest
    static func create<T: NSManagedObject>(
        entityName: String,
        predicate: NSPredicate? = nil,
        sortDescriptors: [NSSortDescriptor] = [],
        fetchLimit: Int = 0,
        relationshipKeyPathsForPrefetching: [String] = [],
        returnsObjectsAsFaults: Bool = false
    ) -> NSFetchRequest<T> {
        let request = NSFetchRequest<T>(entityName: entityName)
        request.predicate = predicate
        request.sortDescriptors = sortDescriptors
        request.fetchLimit = fetchLimit
        request.relationshipKeyPathsForPrefetching = relationshipKeyPathsForPrefetching
        request.returnsObjectsAsFaults = returnsObjectsAsFaults
        return request
    }
    
    // MARK: - SwiftUI FetchRequest Builders
    
    /// Creates a SwiftUI FetchRequest for Athletes
    /// - Parameters:
    ///   - team: Optional team to filter by
    ///   - sortByName: Whether to sort by name (default: true)
    /// - Returns: Configured SwiftUI FetchRequest
    static func createAthleteFetchRequest(for team: Team?, sortByName: Bool = true) -> FetchRequest<Athlete> {
        let sortDescriptors = sortByName ? 
            [NSSortDescriptor(keyPath: \Athlete.name, ascending: true)] : []
        
        return FetchRequest<Athlete>(
            sortDescriptors: sortDescriptors,
            predicate: team != nil ? NSPredicate(format: "team == %@", team!) : NSPredicate(value: false)
        )
    }
    
    /// Creates a SwiftUI FetchRequest for Athletes from a skill's team
    /// - Parameters:
    ///   - skill: The skill to get team from
    ///   - sortByName: Whether to sort by name (default: true)
    /// - Returns: Configured SwiftUI FetchRequest
    static func createAthleteFetchRequest(from skill: Skill, sortByName: Bool = true) -> FetchRequest<Athlete> {
        let team = skill.routine?.team ?? skill.section?.routine?.team
        return createAthleteFetchRequest(for: team, sortByName: sortByName)
    }
    
    // MARK: - NSFetchRequest Builders for Common Entities
    
    /// Creates an optimized NSFetchRequest for Athletes of a team
    /// - Parameters:
    ///   - team: The team to filter by
    ///   - sortByName: Whether to sort by name (default: true)
    /// - Returns: Configured NSFetchRequest
    static func createAthleteFetchRequest(for team: Team, sortByName: Bool = true) -> NSFetchRequest<Athlete> {
        let sortDescriptors = sortByName ? 
            [NSSortDescriptor(key: "name", ascending: true)] : []
        
        return create(
            entityName: "Athlete",
            predicate: NSPredicate(format: "team == %@", team),
            sortDescriptors: sortDescriptors
        )
    }
    
    /// Creates an optimized NSFetchRequest for Practice Sessions of a team
    /// - Parameter team: The team to filter by
    /// - Returns: Configured NSFetchRequest
    static func createPracticeSessionFetchRequest(for team: Team) -> NSFetchRequest<PracticeSession> {
        return create(
            entityName: "PracticeSession",
            predicate: NSPredicate(format: "team == %@", team),
            sortDescriptors: [NSSortDescriptor(keyPath: \PracticeSession.date, ascending: false)]
        )
    }
    
    /// Creates an optimized NSFetchRequest for Skills of a routine
    /// - Parameter routine: The routine to filter by
    /// - Returns: Configured NSFetchRequest
    static func createSkillFetchRequest(for routine: Routine) -> NSFetchRequest<Skill> {
        return create(
            entityName: "Skill",
            predicate: NSPredicate(format: "routine == %@", routine),
            sortDescriptors: [
                NSSortDescriptor(keyPath: \Skill.sectionOrder, ascending: true),
                NSSortDescriptor(keyPath: \Skill.name, ascending: true)
            ]
        )
    }
    
    /// Creates an optimized NSFetchRequest for Stunt Groups of a team
    /// - Parameter team: The team to filter by
    /// - Returns: Configured NSFetchRequest
    static func createStuntGroupFetchRequest(for team: Team) -> NSFetchRequest<StuntGroup> {
        return create(
            entityName: "StuntGroup",
            predicate: NSPredicate(format: "team == %@", team),
            sortDescriptors: [NSSortDescriptor(key: "name", ascending: true)]
        )
    }
    
    // MARK: - Team Filtering Utilities
    
    /// Validates that athletes belong to the expected team (production method)
    /// - Parameters:
    ///   - athletes: The fetched athletes
    ///   - expectedTeam: The expected team
    /// - Returns: True if all athletes belong to the expected team
    static func validateAthletesBelongToTeam(athletes: [Athlete], expectedTeam: Team?) -> Bool {
        guard let expectedTeam = expectedTeam else {
            return athletes.isEmpty
        }
        
        return athletes.allSatisfy { athlete in
            athlete.team?.objectID == expectedTeam.objectID
        }
    }
    
    #if DEBUG
    /// Validates that a view is properly filtering by team (debug-only)
    /// - Parameters:
    ///   - athletes: The fetched athletes
    ///   - expectedTeam: The expected team
    /// - Returns: True if all athletes belong to the expected team
    static func validateTeamFiltering(athletes: [Athlete], expectedTeam: Team?) -> Bool {
        return validateAthletesBelongToTeam(athletes: athletes, expectedTeam: expectedTeam)
    }
    #endif
    
    /// Gets the team from various skill contexts
    /// - Parameter skill: The skill to extract team from
    /// - Returns: The team if found, nil otherwise
    static func getTeamFromSkill(_ skill: Skill) -> Team? {
        return skill.routine?.team ?? skill.section?.routine?.team
    }
}

// MARK: - View Extension for Team Filtering Validation

extension View {
    /// Validates that the current view is properly filtering athletes by team
    /// This is a development-only check that can be removed in production
    func validateTeamFiltering(athletes: [Athlete], expectedTeam: Team?) -> some View {
        #if DEBUG
        let _ = CoreDataRequestBuilder.validateTeamFiltering(athletes: athletes, expectedTeam: expectedTeam)
        #endif
        return self
    }
}
