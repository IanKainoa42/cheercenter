//
//  ValidationUtils.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation

/// Utility functions for validating Core Data relationships and data integrity
struct ValidationUtils {

    // MARK: - Stunt Group Form Validation

    /// Validates stunt group form data
    /// - Parameters:
    ///   - selectedFlyerId: Selected flyer ID
    ///   - selectedSpotterId: Selected spotter ID
    ///   - selectedMainBaseId: Selected main base ID
    ///   - selectedSideBaseId: Selected side base ID
    ///   - selectedFrontSpotId: Selected front spot ID
    /// - Returns: True if form is valid
    static func validateStuntGroupForm(
        selectedFlyerId: String?,
        selectedSpotterId: String?,
        selectedMainBaseId: String?,
        selectedSideBaseId: String?,
        selectedFrontSpotId: String?
    ) -> Bool {
        // Basic validation - at least flyer, spotter, and main base should be selected
        return selectedFlyerId != nil && selectedSpotterId != nil && selectedMainBaseId != nil
    }

    /// Checks for duplicate assignments in stunt group
    /// - Parameter assignment: The assignment to check
    /// - Returns: True if there are duplicate assignments
    static func hasDuplicateAssignments(_ assignment: StuntGroupStringAssignment) -> Bool {
        let assignments = [
            assignment.selectedFlyerId,
            assignment.selectedSpotterId,
            assignment.selectedMainBaseId,
            assignment.selectedSideBaseId,
            assignment.selectedFrontSpotId,
        ].compactMap { $0 }

        return Set(assignments).count != assignments.count
    }

    // MARK: - Team Validation

    /// Validates that athletes belong to the expected team
    /// - Parameters:
    ///   - athletes: The fetched athletes
    ///   - expectedTeam: The expected team
    /// - Returns: True if all athletes belong to the expected team
    static func validateAthletesBelongToTeam(athletes: [Athlete], expectedTeam: Team?) -> Bool {
        guard let expectedTeam = expectedTeam else {
            return athletes.isEmpty
        }

        return athletes.allSatisfy { athlete in
            athlete.team == expectedTeam
        }
    }

    /// Validates that stunt groups belong to the expected team
    /// - Parameters:
    ///   - stuntGroups: The fetched stunt groups
    ///   - expectedTeam: The expected team
    /// - Returns: True if all stunt groups belong to the expected team
    static func validateStuntGroupsBelongToTeam(stuntGroups: [StuntGroup], expectedTeam: Team?)
        -> Bool
    {
        guard let expectedTeam = expectedTeam else {
            return stuntGroups.isEmpty
        }

        return stuntGroups.allSatisfy { stuntGroup in
            stuntGroup.team == expectedTeam
        }
    }

    /// Validates that skills belong to the expected routine
    /// - Parameters:
    ///   - skills: The fetched skills
    ///   - expectedRoutine: The expected routine
    /// - Returns: True if all skills belong to the expected routine
    static func validateSkillsBelongToRoutine(skills: [Skill], expectedRoutine: Routine?) -> Bool {
        guard let expectedRoutine = expectedRoutine else {
            return skills.isEmpty
        }

        return skills.allSatisfy { skill in
            skill.routine == expectedRoutine
        }
    }

    // MARK: - Debug Validation (Development Only)

    #if DEBUG
        /// Validates that a view is properly filtering by team (debug-only)
        /// - Parameters:
        ///   - athletes: The fetched athletes
        ///   - expectedTeam: The expected team
        /// - Returns: True if all athletes belong to the expected team
        static func validateTeamFiltering(athletes: [Athlete], expectedTeam: Team?) -> Bool {
            let isValid = validateAthletesBelongToTeam(
                athletes: athletes, expectedTeam: expectedTeam)

            if !isValid {
                AppLogger.coreData("Team filtering validation failed:", level: .warning)
                AppLogger.coreData("Expected team: \(expectedTeam?.name ?? "nil")", level: .warning)
                AppLogger.coreData("Athletes count: \(athletes.count)", level: .warning)
                for athlete in athletes {
                    AppLogger.coreData(
                        "- \(athlete.name ?? "Unknown"): \(athlete.team?.name ?? "No team")",
                        level: .warning)
                }
            }

            return isValid
        }

        /// Validates that a view is properly filtering stunt groups by team (debug-only)
        /// - Parameters:
        ///   - stuntGroups: The fetched stunt groups
        ///   - expectedTeam: The expected team
        /// - Returns: True if all stunt groups belong to the expected team
        static func validateStuntGroupFiltering(stuntGroups: [StuntGroup], expectedTeam: Team?)
            -> Bool
        {
            let isValid = validateStuntGroupsBelongToTeam(
                stuntGroups: stuntGroups, expectedTeam: expectedTeam)

            if !isValid {
                AppLogger.coreData("Stunt group filtering validation failed:", level: .warning)
                AppLogger.coreData("Expected team: \(expectedTeam?.name ?? "nil")", level: .warning)
                AppLogger.coreData("Stunt groups count: \(stuntGroups.count)", level: .warning)
                for stuntGroup in stuntGroups {
                    AppLogger.coreData(
                        "- \(stuntGroup.name ?? "Unknown"): \(stuntGroup.team?.name ?? "No team")",
                        level: .warning)
                }
            }

            return isValid
        }
    #endif

    // MARK: - Data Integrity Validation

    /// Validates that a team has the required relationships
    /// - Parameter team: The team to validate
    /// - Returns: True if the team has valid relationships
    static func validateTeamIntegrity(team: Team) -> Bool {
        // Check that team has valid properties
        guard let teamName = team.name, !teamName.isEmpty else {
            return false
        }

        // Check that team level is valid
        guard team.level >= 1 && team.level <= 6 else {
            return false
        }

        return true
    }

    /// Validates that an athlete has the required properties
    /// - Parameter athlete: The athlete to validate
    /// - Returns: True if the athlete has valid properties
    static func validateAthleteIntegrity(athlete: Athlete) -> Bool {
        // Check that athlete has valid name
        guard let athleteName = athlete.name, !athleteName.isEmpty else {
            return false
        }

        // Check that athlete belongs to a team
        guard athlete.team != nil else {
            return false
        }

        return true
    }

    /// Validates that a skill has the required properties
    /// - Parameter skill: The skill to validate
    /// - Returns: True if the skill has valid properties
    static func validateSkillIntegrity(skill: Skill) -> Bool {
        // Check that skill has valid name
        guard let skillName = skill.name, !skillName.isEmpty else {
            return false
        }

        // Check that skill belongs to a routine
        guard skill.routine != nil else {
            return false
        }

        return true
    }

    // MARK: - Relationship Validation

    /// Validates that a stunt group has valid athlete assignments
    /// - Parameter stuntGroup: The stunt group to validate
    /// - Returns: True if the stunt group has valid athlete assignments
    static func validateStuntGroupIntegrity(stuntGroup: StuntGroup) -> Bool {
        // Check that stunt group has valid name
        guard let stuntGroupName = stuntGroup.name, !stuntGroupName.isEmpty else {
            return false
        }

        // Check that stunt group belongs to a team
        guard stuntGroup.team != nil else {
            return false
        }

        // Check that all athletes in the stunt group belong to the same team
        let athletes = [
            stuntGroup.flyer,
            stuntGroup.spotter,
            stuntGroup.mainBase,
            stuntGroup.sideBase,
            stuntGroup.frontSpot,
        ].compactMap { $0 }

        let team = stuntGroup.team

        return athletes.allSatisfy { athlete in
            athlete.team == team
        }
    }

    /// Validates that a string is not empty after trimming whitespace and newlines.
    /// - Parameters:
    ///   - value: The string to validate.
    ///   - fieldName: The name of the field being validated, used in the error message.
    /// - Returns: An error message string if validation fails, otherwise `nil`.
    static func validateNotEmpty(_ value: String, fieldName: String) -> String? {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "\(fieldName) cannot be empty" : nil
    }

    /// Validates that a value is not `nil`.
    /// - Parameters:
    ///   - value: The value to validate.
    ///   - fieldName: The name of the field being validated, used in the error message.
    /// - Returns: An error message string if validation fails, otherwise `nil`.
    static func validateNotNil<T>(_ value: T?, fieldName: String) -> String? {
        return value == nil ? "\(fieldName) is required" : nil
    }
}
