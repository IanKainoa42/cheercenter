//
//  StuntGroupNamingUtils.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation

/// Shared utilities for stunt group naming and generation
/// Generates secret agent-style code names that are unique and cannot be edited
struct StuntGroupNamingUtils {
    // MARK: - Secret Agent Code Names
    private static let codeNames = [
        // Top Gun inspired
        "Maverick", "Goose", "Iceman", "Viper", "Jester", "Slider", "Hollywood", "Wolfman",
        // Classic agent names
        "Phoenix", "Reaper", "Ghost", "Shadow", "Cobra", "Falcon", "Eagle",
        "Raven", "Wolf", "Lynx", "Puma", "Jaguar", "Panther", "Tiger", "Bear",
        // Action/Cool names
        "Vortex", "Nexus", "Spectre", "Phantom", "Wraith", "Apex", "Nova",
        "Comet", "Blaze", "Frost", "Storm", "Thunder", "Lightning", "Titan",
        // Military/Agent style
        "Ranger", "Scout", "Sentry", "Guardian", "Sentinel", "Warden", "Knight", "Striker",
        "Sabre", "Blade", "Arrow", "Spear", "Dagger", "Shield", "Crossbow", "Mace",
        // Weather/Nature themed
        "Hurricane", "Tsunami", "Avalanche", "Cyclone", "Tempest", "Blizzard", "Monsoon", "Zephyr",
        // Additional cool names
        "Raptor", "Condor", "Hawk", "Osprey", "Merlin", "Kestrel", "Harrier", "Gyrfalcon",
    ]

    /// Generate a unique secret agent code name for a stunt group
    /// - Parameters:
    ///   - skill: The skill the group is for (used for context only)
    ///   - team: The team to ensure uniqueness within
    ///   - context: CoreData context to check existing names
    /// - Returns: A unique code name like "Maverick" or "Phoenix"
    static func generateName(for skill: Skill, team: Team?, context: NSManagedObjectContext)
        -> String
    {
        return generateUniqueName(team: team, context: context)
    }

    /// Generate a unique secret agent code name for a stunt group (overload for string skill name)
    /// - Parameters:
    ///   - skillName: The skill name string (used for context only)
    ///   - team: The team to ensure uniqueness within
    ///   - context: CoreData context to check existing names
    /// - Returns: A unique code name like "Maverick" or "Phoenix"
    static func generateName(for skillName: String, team: Team?, context: NSManagedObjectContext)
        -> String
    {
        return generateUniqueName(team: team, context: context)
    }

    /// Generate a unique code name, checking against existing group names
    private static func generateUniqueName(team: Team?, context: NSManagedObjectContext) -> String {
        // Get existing group names for this team
        let existingNames: Set<String>
        if let team = team {
            let request: NSFetchRequest<StuntGroup> = StuntGroup.fetchRequest()
            request.predicate = NSPredicate(format: "team == %@", team)
            request.propertiesToFetch = ["name"]

            if let groups = try? context.fetch(request) {
                existingNames = Set(groups.compactMap { $0.name })
            } else {
                existingNames = []
            }
        } else {
            existingNames = []
        }

        // Try up to 200 code names to find a unique one
        var attempts = 0
        while attempts < 200 {
            let codeName = codeNames.randomElement() ?? "Maverick"
            var candidate = codeName

            // If name exists, try variations with numbers
            if existingNames.contains(candidate) {
                var number = 2
                while number <= 999 {
                    candidate = "\(codeName) \(number)"
                    if !existingNames.contains(candidate) {
                        return candidate
                    }
                    number += 1
                }
            } else {
                return candidate
            }

            attempts += 1
        }

        // Fallback if we can't find a unique combination
        return
            "\(codeNames.randomElement() ?? "Maverick") \(UUID().uuidString.prefix(4).uppercased())"
    }

    /// Generate a name for a stunt group based on valid flyer name
    /// Format: "[Flyer Name]'s Group" (e.g. "Sarah's Group")
    /// If name exists, appends a number (e.g. "Sarah's Group 2")
    static func generateNameFromFlyer(
        _ flyer: Athlete?, team: Team? = nil, context: NSManagedObjectContext? = nil
    ) -> String {
        guard let flyer = flyer, let flyerName = flyer.name, !flyerName.isEmpty else {
            // Fallback if no flyer
            if let context = context {
                return generateUniqueName(
                    baseName: "Unassigned Group", team: team, context: context)
            }
            return "Unassigned Group"
        }

        // Get first name for shorter groups
        let firstName = flyerName.components(separatedBy: " ").first ?? flyerName
        let baseName = "\(firstName)'s Group"

        if let context = context {
            return generateUniqueName(baseName: baseName, team: team, context: context)
        }

        return baseName
    }

    /// Generate a unique name based on a root name
    static func generateUniqueName(baseName: String, team: Team?, context: NSManagedObjectContext)
        -> String
    {
        // Get existing group names for this team
        let existingNames: Set<String>
        if let team = team {
            let request: NSFetchRequest<StuntGroup> = StuntGroup.fetchRequest()
            request.predicate = NSPredicate(format: "team == %@", team)
            request.propertiesToFetch = ["name"]

            if let groups = try? context.fetch(request) {
                existingNames = Set(groups.compactMap { $0.name })
            } else {
                existingNames = []
            }
        } else {
            existingNames = []
        }

        // If base name doesn't exist, return it
        if !existingNames.contains(baseName) {
            return baseName
        }

        // Try appending numbers
        var number = 2
        while number <= 100 {
            let candidate = "\(baseName) \(number)"
            if !existingNames.contains(candidate) {
                return candidate
            }
            number += 1
        }

        // Fallback
        return "\(baseName) \(UUID().uuidString.prefix(4))"
    }

    /// Backwards compatibility wrapper for code name generation (now uses Unassigned Group)
    private static func generateUniqueName(team: Team?, context: NSManagedObjectContext) -> String {
        return generateUniqueName(baseName: "Group", team: team, context: context)
    }

    // MARK: - Legacy Methods (for backward compatibility)

    /// Legacy method - generates code name using team context if available
    static func generateName(for skill: Skill) -> String {
        // Try to get context from skill if possible
        if let context = skill.managedObjectContext,
            let team = (skill.routine?.team ?? skill.section?.routine?.team)
        {
            return generateName(for: skill, team: team, context: context)
        }
        return codeNames.randomElement() ?? "Maverick"
    }

    /// Legacy method - generates code name
    static func generateName(for skillName: String) -> String {
        return codeNames.randomElement() ?? "Maverick"
    }
}
