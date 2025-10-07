//
//  SharedTypes.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import Foundation

// MARK: - Shared Types

/// Represents the type of skill for quantity management
enum SkillQuantityType {
    case individual
    case group
    case multiAttempt
}

// MARK: - SkillQuantityType Extensions

extension SkillQuantityType {
    /// Returns the appropriate unit string for quantity management
    var quantityUnit: String {
        switch self {
        case .individual:
            return "athletes"
        case .group:
            return "stunt groups"
        case .multiAttempt:
            return "attempts"
        }
    }
    
    /// Returns the appropriate label for quantity management
    var quantityLabel: String {
        switch self {
        case .individual:
            return "Athletes Assigned"
        case .group:
            return "Stunt Groups"
        case .multiAttempt:
            return "Attempts"
        }
    }
}
