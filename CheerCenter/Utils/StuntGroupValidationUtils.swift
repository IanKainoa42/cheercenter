//
//  StuntGroupValidationUtils.swift
//  CheerCenter
//
//  Created by Assistant on 2025-01-27.
//

import Foundation
import CoreData

/// Utility functions for validating stunt group assignments
struct StuntGroupValidationUtils {
    
    /// Validates that all required fields are filled and no duplicates exist
    static func isFormValid(selectedFlyerId: String?) -> Bool {
        return selectedFlyerId != nil && !hasDuplicateAssignments(
            selectedFlyerId: selectedFlyerId,
            selectedSpotterId: nil,
            selectedMainBaseId: nil,
            selectedSideBaseId: nil,
            selectedFrontSpotId: nil
        )
    }
    
    /// Validates that all required fields are filled and no duplicates exist
    static func isFormValid(
        selectedFlyerId: String?,
        selectedSpotterId: String?,
        selectedMainBaseId: String?,
        selectedSideBaseId: String?,
        selectedFrontSpotId: String?
    ) -> Bool {
        return selectedFlyerId != nil && !hasDuplicateAssignments(
            selectedFlyerId: selectedFlyerId,
            selectedSpotterId: selectedSpotterId,
            selectedMainBaseId: selectedMainBaseId,
            selectedSideBaseId: selectedSideBaseId,
            selectedFrontSpotId: selectedFrontSpotId
        )
    }
    
    /// Checks for duplicate assignments in stunt group positions
    static func hasDuplicateAssignments(
        selectedFlyerId: String?,
        selectedSpotterId: String?,
        selectedMainBaseId: String?,
        selectedSideBaseId: String?,
        selectedFrontSpotId: String?
    ) -> Bool {
        let assignedIDs = [
            selectedFlyerId,
            selectedSpotterId,
            selectedMainBaseId,
            selectedSideBaseId,
            selectedFrontSpotId
        ].compactMap { $0 }
        
        return assignedIDs.count != Set(assignedIDs).count
    }
    
    /// Gets a list of duplicate assignments for user feedback
    static func duplicateAssignmentsMessage(
        selectedFlyerId: String?,
        selectedSpotterId: String?,
        selectedMainBaseId: String?,
        selectedSideBaseId: String?,
        selectedFrontSpotId: String?,
        athleteLookup: (String) -> Athlete?
    ) -> String {
        let assignedIDs = [
            selectedFlyerId,
            selectedSpotterId,
            selectedMainBaseId,
            selectedSideBaseId,
            selectedFrontSpotId
        ].compactMap { $0 }
        
        let uniqueIDs = Set(assignedIDs)
        if assignedIDs.count != uniqueIDs.count {
            let duplicates = assignedIDs.filter { id in
                assignedIDs.filter { $0 == id }.count > 1
            }
            
            if let duplicateID = duplicates.first,
               let athlete = athleteLookup(duplicateID) {
                return "\(athlete.name ?? NSLocalizedString("Unknown athlete", comment: "Fallback text for unknown athlete name")) is assigned to multiple positions"
            }
        }
        return ""
    }
}
