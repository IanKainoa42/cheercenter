//
//  AthleteNameFormatter.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation

// MARK: - Athlete Name Formatter

struct AthleteNameFormatter {
    /// Returns a short name for the athlete (first name only)
    static func shortName(for athlete: Athlete) -> String {
        // Validate the athlete first
        guard CoreDataSafetyUtils.isValidObject(athlete) else {
            return "Unknown Athlete"
        }

        // Prefer firstName if available
        if let firstName = athlete.firstName, !firstName.isEmpty {
            return firstName
        }

        // Fall back to parsing from legacy name
        guard let name = athlete.name, !name.isEmpty else {
            return "Unknown Athlete"
        }

        // Check if the name is in "Last, First" format (with comma)
        if name.contains(",") {
            let components = name.components(separatedBy: ",")
            // Take the part after the comma (first name) and trim whitespace
            if components.count >= 2 {
                return components[1].trimmingCharacters(in: .whitespaces)
            }
        }

        // For "First Last" format, take the first word
        let components = name.components(separatedBy: " ")
        return components.first ?? name
    }

    /// Returns a display name for the athlete among a list of athletes
    static func displayName(for athlete: Athlete, among athletes: [Athlete]) -> String {
        // Validate the athlete first
        guard CoreDataSafetyUtils.isValidObject(athlete) else {
            return "Unknown Athlete"
        }

        let shortName = self.shortName(for: athlete)

        // Check if we need to disambiguate - filter out invalid athletes
        let validAthletes = athletes.filter { CoreDataSafetyUtils.isValidObject($0) }
        let sameShortName = validAthletes.filter { self.shortName(for: $0) == shortName }

        if sameShortName.count > 1 {
            // Need to disambiguate - use full name
            return fullName(for: athlete)
        }

        return shortName
    }

    /// Returns the full name of the athlete
    static func fullName(for athlete: Athlete) -> String {
        // Validate the athlete first
        guard CoreDataSafetyUtils.isValidObject(athlete) else {
            return "Unknown Athlete"
        }

        // Use the displayName property which handles firstName/lastName logic
        return athlete.displayName
    }

    /// Returns initials for the athlete
    static func initials(for athlete: Athlete) -> String {
        // Validate the athlete first
        guard CoreDataSafetyUtils.isValidObject(athlete) else {
            return "??"
        }

        // Prefer firstName/lastName if available
        let first = athlete.firstName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let last = athlete.lastName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        if !first.isEmpty && !last.isEmpty {
            let firstInitial = first.first?.uppercased() ?? ""
            let lastInitial = last.first?.uppercased() ?? ""
            return firstInitial + lastInitial
        }

        // Fall back to parsing from legacy name
        guard let name = athlete.name, !name.isEmpty else {
            return "??"
        }

        // Handle "Last, First" format
        if name.contains(",") {
            let components = name.components(separatedBy: ",")
            if components.count >= 2 {
                // For "Last, First" format, take first letter of Last name and first letter of First name
                let lastInitial = components[0].trimmingCharacters(in: .whitespaces).first?
                    .uppercased()
                let firstInitial = components[1].trimmingCharacters(in: .whitespaces).first?
                    .uppercased()

                if let last = lastInitial, let first = firstInitial {
                    return String(first) + String(last)
                }
            }
        }

        // For "First Last" format, take first letter of each word
        let components = name.components(separatedBy: " ")
        let initials = components.compactMap { $0.first?.uppercased() }

        if initials.isEmpty {
            return "??"
        } else if initials.count == 1 {
            return String(initials[0])
        } else {
            return String(initials[0]) + String(initials[1])
        }
    }
}
