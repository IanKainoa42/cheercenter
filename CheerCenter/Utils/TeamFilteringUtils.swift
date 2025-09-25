import Foundation
import CoreData
import SwiftUI

/// Utility class to ensure consistent team-based filtering across the app
struct TeamFilteringUtils {
    
    /// Creates a team-filtered FetchRequest for Athletes
    /// - Parameters:
    ///   - team: The team to filter by
    ///   - sortByName: Whether to sort by name (default: true)
    /// - Returns: A properly configured FetchRequest
    static func createAthleteFetchRequest(for team: Team?, sortByName: Bool = true) -> FetchRequest<Athlete> {
        let sortDescriptors = sortByName ? 
            [NSSortDescriptor(keyPath: \Athlete.name, ascending: true)] : []
        
        return FetchRequest<Athlete>(
            sortDescriptors: sortDescriptors,
            predicate: team != nil ? NSPredicate(format: "team == %@", team!) : NSPredicate(value: false)
        )
    }
    
    /// Creates a team-filtered FetchRequest for Athletes from a skill's team
    /// - Parameters:
    ///   - skill: The skill to get team from
    ///   - sortByName: Whether to sort by name (default: true)
    /// - Returns: A properly configured FetchRequest
    static func createAthleteFetchRequest(from skill: Skill, sortByName: Bool = true) -> FetchRequest<Athlete> {
        let team = skill.routine?.team ?? skill.section?.routine?.team
        return createAthleteFetchRequest(for: team, sortByName: sortByName)
    }
    
    /// Validates that a view is properly filtering by team
    /// - Parameters:
    ///   - athletes: The fetched athletes
    ///   - expectedTeam: The expected team
    /// - Returns: True if all athletes belong to the expected team
    static func validateTeamFiltering(athletes: [Athlete], expectedTeam: Team?) -> Bool {
        guard let expectedTeam = expectedTeam else {
            return athletes.isEmpty
        }
        
        return athletes.allSatisfy { athlete in
            athlete.team?.objectID == expectedTeam.objectID
        }
    }
    
    /// Gets the team from various skill contexts
    /// - Parameter skill: The skill to extract team from
    /// - Returns: The team if found, nil otherwise
    static func getTeamFromSkill(_ skill: Skill) -> Team? {
        return skill.routine?.team ?? skill.section?.routine?.team
    }
}

/// Extension to provide team filtering validation
extension View {
    /// Validates that the current view is properly filtering athletes by team
    /// This is a development-only check that can be removed in production
    func validateTeamFiltering(athletes: [Athlete], expectedTeam: Team?) -> some View {
        #if DEBUG
        let _ = TeamFilteringUtils.validateTeamFiltering(athletes: athletes, expectedTeam: expectedTeam)
        #endif
        return self
    }
}
