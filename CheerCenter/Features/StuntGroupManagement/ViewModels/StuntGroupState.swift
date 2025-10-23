//
//  StuntGroupState.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//
import CoreData
import Foundation
import SwiftUI

// MARK: - Shared Stunt Group State Management

@MainActor
class StuntGroupState: ObservableObject {
    static let defaultGroupName = NSLocalizedString("Select a Flyer", comment: "Default group name when no flyer selected")
    static let unknownFlyerName = NSLocalizedString("Unknown Flyer", comment: "Default group name when flyer is unknown")
    
    @Published var selectedFlyerId: NSManagedObjectID?
    @Published var selectedSpotterId: NSManagedObjectID?
    @Published var selectedMainBaseId: NSManagedObjectID?
    @Published var selectedSideBaseId: NSManagedObjectID?
    @Published var selectedFrontSpotId: NSManagedObjectID?
    @Published var groupName: String = StuntGroupState.defaultGroupName
    
    // MARK: - Computed Properties
    
    var hasAnyAssignments: Bool {
        selectedFlyerId != nil ||
        selectedSpotterId != nil ||
        selectedMainBaseId != nil ||
        selectedSideBaseId != nil ||
        selectedFrontSpotId != nil
    }
    
    var allSelectedIds: Set<NSManagedObjectID> {
        Set([
            selectedFlyerId,
            selectedSpotterId,
            selectedMainBaseId,
            selectedSideBaseId,
            selectedFrontSpotId,
        ].compactMap { $0 })
    }
    
    /// Checks if the form has the minimum required positions filled.
    var isFormValid: Bool {
        let hasFlyer = selectedFlyerId != nil
        let hasSpotter = selectedSpotterId != nil
        let hasAtLeastOneBase = selectedMainBaseId != nil || selectedSideBaseId != nil
        
        return hasFlyer && hasSpotter && hasAtLeastOneBase && !hasDuplicateAssignments
    }
    
    /// Checks if any athlete is assigned to more than one position.
    var hasDuplicateAssignments: Bool {
        let assignedIDs = [selectedFlyerId, selectedSpotterId, selectedMainBaseId, selectedSideBaseId, selectedFrontSpotId].compactMap { $0 }
        // If the count of unique IDs (in the Set) is less than the total number of assigned IDs, there are duplicates.
        return Set(assignedIDs).count < assignedIDs.count
    }
    
    /// Provides a user-facing error message for the current validation state.
    var validationErrorMessage: String {
        if hasDuplicateAssignments {
            return "Each athlete can only be assigned to one position."
        } else if !isFormValid {
            return "A stunt group requires at least a flyer, a spotter, and one base."
        }
        return "An unknown validation error occurred."
    }
    
    // MARK: - Methods
    
    func clearAllSelections() {
        selectedFlyerId = nil
        selectedSpotterId = nil
        selectedMainBaseId = nil
        selectedSideBaseId = nil
        selectedFrontSpotId = nil
        groupName = StuntGroupState.defaultGroupName
    }
    
    func isAthleteSelectedInOtherPosition(_ athleteId: NSManagedObjectID?, excluding role: StuntRole) -> Bool {
        guard let athleteId = athleteId, !athleteId.isTemporaryID else { return false }

        var positions: [StuntRole: NSManagedObjectID?] = [
            .flyer: selectedFlyerId,
            .spotter: selectedSpotterId,
            .mainBase: selectedMainBaseId,
            .sideBase: selectedSideBaseId,
            .frontSpot: selectedFrontSpotId
        ]

        // Remove the role we are currently assigning to, so we only check *other* positions.
        positions.removeValue(forKey: role)

        // Check if the athleteId exists in any of the other positions.
        return positions.values.contains { $0 == athleteId }
    }
    
    func updateGroupName(from flyer: Athlete?) {
        if let flyer = flyer {
            if let name = flyer.name?.trimmingCharacters(in: .whitespacesAndNewlines),
               !name.isEmpty {
                groupName = name
            } else {
                groupName = StuntGroupState.unknownFlyerName
            }
        } else {
            groupName = StuntGroupState.defaultGroupName
        }
    }
    
    func athlete(for id: NSManagedObjectID?, from athletes: [Athlete]) -> Athlete? {
        guard let id = id else { return nil }
        return athletes.first { athlete in
            CoreDataSafetyUtils.isValidObject(athlete) &&
            CoreDataSafetyUtils.safeGetObjectID(athlete) == id
        }
    }
    
    // MARK: - Initialization
    
    init() {}
    
    init(from stuntGroup: StuntGroup) {
        self.selectedFlyerId = CoreDataSafetyUtils.safeGetObjectID(stuntGroup.flyer)
        self.selectedSpotterId = CoreDataSafetyUtils.safeGetObjectID(stuntGroup.spotter)
        self.selectedMainBaseId = CoreDataSafetyUtils.safeGetObjectID(stuntGroup.mainBase)
        self.selectedSideBaseId = CoreDataSafetyUtils.safeGetObjectID(stuntGroup.sideBase)
        self.selectedFrontSpotId = CoreDataSafetyUtils.safeGetObjectID(stuntGroup.frontSpot)
        if let name = stuntGroup.name?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty {
            self.groupName = name
        } else {
            self.groupName = StuntGroupState.defaultGroupName
        }
    }
}
