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
        CoreDataSafetyUtils.isValidObject(athlete)
    }
    
    /// Validates that a skill object is safe to use
    /// - Parameter skill: The skill to validate
    /// - Returns: True if skill is valid and safe to use
    static func isValidSkill(_ skill: Skill) -> Bool {
        CoreDataSafetyUtils.isValidObject(skill)
    }
    
    /// Validates that a stunt group object is safe to use
    /// - Parameter group: The stunt group to validate
    /// - Returns: True if group is valid and safe to use
    static func isValidStuntGroup(_ group: StuntGroup) -> Bool {
        CoreDataSafetyUtils.isValidObject(group)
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
    
    /// Validates stunt group form data for duplicates and required fields
    /// - Parameters:
    ///   - selectedFlyerId: The ID of the selected flyer (required)
    ///   - selectedSpotterId: The ID of the selected spotter (optional)
    ///   - selectedMainBaseId: The ID of the selected main base (optional)
    ///   - selectedSideBaseId: The ID of the selected side base (optional)
    ///   - selectedFrontSpotId: The ID of the selected front spot (optional)
    /// - Returns: True if form is valid (flyer selected and no duplicates)
    static func validateStuntGroupForm(
        selectedFlyerId: String?,
        selectedSpotterId: String? = nil,
        selectedMainBaseId: String? = nil,
        selectedSideBaseId: String? = nil,
        selectedFrontSpotId: String? = nil
    ) -> Bool {
        // Validate that flyer is selected and not empty
        guard let flyerId = selectedFlyerId, !flyerId.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return false
        }
        
        let assignedIDs = [flyerId, selectedSpotterId, selectedMainBaseId, selectedSideBaseId, selectedFrontSpotId]
            .compactMap { $0 }
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        
        // Check for duplicates
        return assignedIDs.count == Set(assignedIDs).count
    }
    
    /// Validates that a routine has valid structure
    /// - Parameter routine: The routine to validate
    /// - Returns: True if routine has valid structure
    static func validateRoutine(_ routine: Routine) -> Bool {
        routine.team != nil && routine.id != nil
    }
    
    // MARK: - Stunt Group Assignment Validation
    
    /// Validates that no athlete is assigned to multiple positions
    /// - Parameter assignment: The stunt group assignment to validate
    /// - Returns: True if no duplicates exist
    static func hasDuplicateAssignments(_ assignment: StuntGroupStringAssignment) -> Bool {
        let assignedIDs = assignment.assignedIDs
        return assignedIDs.count != Set(assignedIDs).count
    }
    
    /// Generates a message describing duplicate assignments
    /// - Parameters:
    ///   - assignment: The stunt group assignment to check
    ///   - athleteLookup: Function to look up athlete names by ID
    /// - Returns: Message describing duplicate assignments
    static func duplicateAssignmentsMessage(
        _ assignment: StuntGroupStringAssignment,
        athleteLookup: (String) -> Athlete?
    ) -> String {
        let assignedIDs = assignment.assignedIDs
        let uniqueIDs = Set(assignedIDs)
        
        if assignedIDs.count == uniqueIDs.count {
            return ""
        }
        
        // Find duplicates
        var duplicateGroups: [String: [String]] = [:]
        for id in assignedIDs {
            if let athlete = athleteLookup(id) {
                let name = athlete.name ?? "Unknown Athlete"
                duplicateGroups[name, default: []].append(id)
            }
        }
        
        let duplicates = duplicateGroups.filter { $0.value.count > 1 }
        if duplicates.isEmpty {
            return NSLocalizedString("Some athletes are assigned to multiple positions", comment: "Generic duplicate assignment message")
        }
        
        let duplicateNames = duplicates.keys.sorted()
        return NSLocalizedString("Duplicate assignments: \(duplicateNames.joined(separator: ", "))", comment: "Specific duplicate assignment message")
    }
}
