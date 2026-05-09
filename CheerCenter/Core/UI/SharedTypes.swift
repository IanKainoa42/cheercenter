//
//  SharedTypes.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import Foundation

// MARK: - Shared Types

/// Standardized selection mode for lists and pickers
public enum SelectionMode {
    case none
    case single
    case multi
}

/// Standardized input style for editors and forms
public enum InputStyle {
    /// detailed editing with dropdown pickers
    case pickers
    /// rapid entry with selection chips
    case chips
}

/// Represents the type of skill for quantity management
enum SkillQuantityType {
    case individual
    case group
}

/// Inspector mode for the skill inspector panel
enum InspectorMode {
    case none
    case edit
    case bulk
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
        }
    }
    
    /// Returns the appropriate label for quantity management
    var quantityLabel: String {
        switch self {
        case .individual:
            return "Athletes Assigned"
        case .group:
            return "Stunt Groups"
        }
    }
}
