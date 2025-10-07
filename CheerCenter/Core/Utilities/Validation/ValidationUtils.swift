//
//  ValidationUtils.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation

/// Pure validation utilities that don't depend on SwiftUI
/// This module can be imported by non-UI code without bringing in SwiftUI dependencies
struct ValidationUtils {
    // MARK: - Team Filtering Validation
    
    /// Validates that athletes belong to the expected team
    /// - Parameters:
    ///   - athletes: The athletes to validate
    ///   - expectedTeam: The expected team
    /// - Returns: True if all athletes belong to the expected team
    static func validateAthletesBelongToTeam(athletes: [Athlete], expectedTeam: Team?) -> Bool {
        guard let expectedTeam = expectedTeam else {
            // If no expected team, all athletes should have no team
            return athletes.allSatisfy { $0.team == nil }
        }
        
        // All athletes should belong to the expected team
        return athletes.allSatisfy { athlete in
            guard let athleteTeam = athlete.team else { return false }
            return athleteTeam.objectID == expectedTeam.objectID
        }
    }
    
    /// Validates that a view is properly filtering by team (debug-only)
    /// - Parameters:
    ///   - athletes: The fetched athletes
    ///   - expectedTeam: The expected team
    /// - Returns: True if all athletes belong to the expected team
    static func validateTeamFiltering(athletes: [Athlete], expectedTeam: Team?) -> Bool {
        validateAthletesBelongToTeam(athletes: athletes, expectedTeam: expectedTeam)
    }
    
    // MARK: - Data Validation
    
    /// Validates that a skill has required properties
    /// - Parameter skill: The skill to validate
    /// - Returns: True if skill has required properties
    static func validateSkill(_ skill: Skill) -> Bool {
        !(skill.name?.isEmpty ?? true) &&
        !(skill.difficulty?.isEmpty ?? true)
    }
    
    /// Validates that an athlete object is safe to use
    /// - Parameter athlete: The athlete to validate
    /// - Returns: True if athlete is valid and safe to use
    static func isValidAthlete(_ athlete: Athlete) -> Bool {
        return CoreDataSafetyUtils.isValidObject(athlete)
    }
    
    /// Validates that a skill object is safe to use
    /// - Parameter skill: The skill to validate
    /// - Returns: True if skill is valid and safe to use
    static func isValidSkill(_ skill: Skill) -> Bool {
        return CoreDataSafetyUtils.isValidObject(skill)
    }
    
    /// Validates that a stunt group object is safe to use
    /// - Parameter group: The stunt group to validate
    /// - Returns: True if group is valid and safe to use
    static func isValidStuntGroup(_ group: StuntGroup) -> Bool {
        return CoreDataSafetyUtils.isValidObject(group)
    }
    
    /// Validates that an athlete has required properties
    /// - Parameter athlete: The athlete to validate
    /// - Returns: True if athlete has required properties
    static func validateAthlete(_ athlete: Athlete) -> Bool {
        !(athlete.name?.isEmpty ?? true)
    }
    
    /// Validates that a team has required properties
    /// - Parameter team: The team to validate
    /// - Returns: True if team has required properties
    static func validateTeam(_ team: Team) -> Bool {
        !(team.name?.isEmpty ?? true)
    }
    
    // MARK: - Relationship Validation
    
    /// Validates that a stunt group has valid athlete assignments
    /// - Parameter stuntGroup: The stunt group to validate
    /// - Returns: True if stunt group has valid assignments
    static func validateStuntGroupAssignments(_ stuntGroup: StuntGroup) -> Bool {
        // At minimum, a stunt group should have a flyer
        stuntGroup.flyer != nil
    }
    
    /// Validates that a routine has valid structure
    /// - Parameter routine: The routine to validate
    /// - Returns: True if routine has valid structure
    static func validateRoutine(_ routine: Routine) -> Bool {
        routine.team != nil && routine.id != nil
    }
}
