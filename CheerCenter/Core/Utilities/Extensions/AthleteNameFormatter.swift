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
        
        guard let name = athlete.name, !name.isEmpty else {
            return "Unknown Athlete"
        }
        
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
            return athlete.name ?? "Unknown Athlete"
        }
        
        return shortName
    }
    
    /// Returns the full name of the athlete
    static func fullName(for athlete: Athlete) -> String {
        athlete.name ?? "Unknown Athlete"
    }
    
    /// Returns initials for the athlete
    static func initials(for athlete: Athlete) -> String {
        // Validate the athlete first
        guard CoreDataSafetyUtils.isValidObject(athlete) else {
            return "??"
        }
        
        guard let name = athlete.name, !name.isEmpty else {
            return "??"
        }
        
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
