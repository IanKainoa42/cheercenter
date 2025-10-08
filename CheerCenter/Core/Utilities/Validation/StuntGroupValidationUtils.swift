//
//  StuntGroupValidationUtils.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation

// MARK: - Error Types

/// Errors that can occur during stunt group validation
enum StuntGroupValidationError: LocalizedError, Equatable {
    case emptyFlyerId
    case invalidIdFormat(String)
    case duplicateAssignment(String)
    
    var errorDescription: String? {
        switch self {
        case .emptyFlyerId:
            return "Flyer must be selected"
        case .invalidIdFormat(let id):
            return "Invalid ID format: \(id)"
        case .duplicateAssignment(let athleteName):
            return "\(athleteName) is assigned to multiple positions"
        }
    }
    
    var recoverySuggestion: String? {
        switch self {
        case .emptyFlyerId:
            return "Please select a flyer for the stunt group"
        case .invalidIdFormat:
            return "Please ensure all athlete IDs are valid"
        case .duplicateAssignment:
            return "Please assign each athlete to only one position"
        }
    }
}

// MARK: - Main Utility

/// Utility functions for validating stunt group assignments
struct StuntGroupValidationUtils {
    // MARK: - Data Structures
    
    /// Represents a stunt group assignment with all position IDs
    /// Note: This is now replaced by StuntGroupStringAssignment in Shared/StuntGroupAssignment.swift
    struct StuntGroupAssignment {
        let selectedFlyerId: String?
        let selectedSpotterId: String?
        let selectedMainBaseId: String?
        let selectedSideBaseId: String?
        let selectedFrontSpotId: String?
        
        /// All assigned IDs as an array, excluding nil and empty values
        var assignedIDs: [String] {
            [selectedFlyerId, selectedSpotterId, selectedMainBaseId, selectedSideBaseId, selectedFrontSpotId]
                .compactMap { $0 }
                .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        }
        
        /// Validates that all IDs are properly formatted
        var isValid: Bool {
            assignedIDs.allSatisfy { isValidIdFormat($0) }
        }
    }
    
    // MARK: - Validation Methods
    
    /// Validates that all required fields are filled and no duplicates exist
    /// - Parameters:
    ///   - selectedFlyerId: The ID of the selected flyer (required)
    ///   - selectedSpotterId: The ID of the selected spotter (optional)
    ///   - selectedMainBaseId: The ID of the selected main base (optional)
    ///   - selectedSideBaseId: The ID of the selected side base (optional)
    ///   - selectedFrontSpotId: The ID of the selected front spot (optional)
    /// - Returns: True if form is valid (flyer selected and no duplicates)
    /// - Throws: `StuntGroupValidationError` if validation fails
    static func validateForm(
        selectedFlyerId: String?,
        selectedSpotterId: String? = nil,
        selectedMainBaseId: String? = nil,
        selectedSideBaseId: String? = nil,
        selectedFrontSpotId: String? = nil
    ) throws {
        // Validate that flyer is selected and not empty
        guard let flyerId = selectedFlyerId, !flyerId.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw StuntGroupValidationError.emptyFlyerId
        }
        
        let assignment = StuntGroupAssignment(
            selectedFlyerId: flyerId,
            selectedSpotterId: selectedSpotterId,
            selectedMainBaseId: selectedMainBaseId,
            selectedSideBaseId: selectedSideBaseId,
            selectedFrontSpotId: selectedFrontSpotId
        )
        
        // Validate ID formats
        guard assignment.isValid else {
            let invalidIds = assignment.assignedIDs.filter { !isValidIdFormat($0) }
            throw StuntGroupValidationError.invalidIdFormat(invalidIds.first ?? "")
        }
        
        // Check for duplicates
        if hasDuplicateAssignments(assignment) {
            let duplicates = findDuplicateIds(assignment)
            if let duplicateId = duplicates.first {
                throw StuntGroupValidationError.duplicateAssignment(duplicateId)
            }
        }
    }
    
    /// Validates that all required fields are filled and no duplicates exist (non-throwing version)
    /// - Parameters:
    ///   - selectedFlyerId: The ID of the selected flyer (required)
    ///   - selectedSpotterId: The ID of the selected spotter (optional)
    ///   - selectedMainBaseId: The ID of the selected main base (optional)
    ///   - selectedSideBaseId: The ID of the selected side base (optional)
    ///   - selectedFrontSpotId: The ID of the selected front spot (optional)
    /// - Returns: True if form is valid (flyer selected and no duplicates)
    static func isFormValid(
        selectedFlyerId: String?,
        selectedSpotterId: String? = nil,
        selectedMainBaseId: String? = nil,
        selectedSideBaseId: String? = nil,
        selectedFrontSpotId: String? = nil
    ) -> Bool {
        do {
            try validateForm(
                selectedFlyerId: selectedFlyerId,
                selectedSpotterId: selectedSpotterId,
                selectedMainBaseId: selectedMainBaseId,
                selectedSideBaseId: selectedSideBaseId,
                selectedFrontSpotId: selectedFrontSpotId
            )
            return true
        } catch {
            return false
        }
    }
    
    /// Checks for duplicate assignments in stunt group positions
    /// - Parameter assignment: The stunt group assignment to validate
    /// - Returns: True if duplicates exist
    static func hasDuplicateAssignments(_ assignment: StuntGroupAssignment) -> Bool {
        let ids = assignment.assignedIDs
        return ids.count != Set(ids).count
    }
    
    // MARK: - User Feedback Methods
    
    /// Gets a list of duplicate assignments for user feedback
    /// - Parameters:
    ///   - assignment: The stunt group assignment to check
    ///   - athleteLookup: Function to lookup athlete by ID
    /// - Returns: User-friendly message about duplicate assignments, or empty string if no duplicates
    static func duplicateAssignmentsMessage(
        _ assignment: StuntGroupAssignment,
        athleteLookup: (String) -> Athlete?
    ) -> String {
        guard hasDuplicateAssignments(assignment) else { return "" }
        
        let duplicates = findDuplicateIds(assignment)
        guard let duplicateId = duplicates.first else { return "An athlete is assigned to multiple positions" }
        
        // Try to get athlete name for better user feedback
        if let athlete = athleteLookup(duplicateId),
           let athleteName = athlete.name, !athleteName.isEmpty {
            return "\(athleteName) is assigned to multiple positions"
        } else {
            return "An athlete is assigned to multiple positions"
        }
    }
    
    // MARK: - Helper Methods
    
    /// Validates that an ID string is properly formatted
    /// - Parameter id: The ID string to validate
    /// - Returns: True if the ID format is valid
    private static func isValidIdFormat(_ id: String) -> Bool {
        let trimmed = id.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Check for empty string
        guard !trimmed.isEmpty else { return false }
        
        // Check for valid URI format (for Core Data URIs) or UUID format
        if trimmed.hasPrefix("x-coredata://") {
            return true // Core Data URI format
        } else if UUID(uuidString: trimmed) != nil {
            return true // UUID format
        } else if !trimmed.isEmpty {
            return true // Any non-empty string is acceptable
        }
        
        return false
    }
    
    /// Finds duplicate IDs in an assignment
    /// - Parameter assignment: The assignment to check
    /// - Returns: Array of duplicate IDs
    private static func findDuplicateIds(_ assignment: StuntGroupAssignment) -> [String] {
        let ids = assignment.assignedIDs
        let frequencyCount = Dictionary(grouping: ids, by: { $0 })
        return frequencyCount.compactMap { id, occurrences in
            occurrences.count > 1 ? id : nil
        }
    }
}
