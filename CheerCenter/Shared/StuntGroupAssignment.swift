//
//  StuntGroupAssignment.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation

// MARK: - Stunt Group Assignment State

/// Represents the current state of stunt group assignments
struct StuntGroupAssignmentState {
    var flyerId: NSManagedObjectID?
    var spotterId: NSManagedObjectID?
    var mainBaseId: NSManagedObjectID?
    var sideBaseId: NSManagedObjectID?
    var frontSpotId: NSManagedObjectID?
    var groupName: String = "Select a Flyer"
    
    // MARK: - Computed Properties
    
    var hasAnyAssignments: Bool {
        flyerId != nil ||
        spotterId != nil ||
        mainBaseId != nil ||
        sideBaseId != nil ||
        frontSpotId != nil
    }
    
    var allSelectedIds: Set<NSManagedObjectID> {
        Set([
            flyerId,
            spotterId,
            mainBaseId,
            sideBaseId,
            frontSpotId,
        ].compactMap { $0 })
    }
    
    // MARK: - Methods
    
    mutating func clearAllSelections() {
        flyerId = nil
        spotterId = nil
        mainBaseId = nil
        sideBaseId = nil
        frontSpotId = nil
        groupName = "Select a Flyer"
    }
    
    func isAthleteSelectedInOtherPosition(_ athleteId: NSManagedObjectID?, forRole role: StuntRole) -> Bool {
        guard let athleteId = athleteId, !athleteId.isTemporaryID else { return false }
        
        switch role {
        case .flyer:
            return [spotterId, mainBaseId, sideBaseId, frontSpotId].contains { $0 == athleteId }
        case .spotter:
            return [flyerId, mainBaseId, sideBaseId, frontSpotId].contains { $0 == athleteId }
        case .mainBase:
            return [flyerId, spotterId, sideBaseId, frontSpotId].contains { $0 == athleteId }
        case .sideBase:
            return [flyerId, spotterId, mainBaseId, frontSpotId].contains { $0 == athleteId }
        case .frontSpot:
            return [flyerId, spotterId, mainBaseId, sideBaseId].contains { $0 == athleteId }
        }
    }
    
    mutating func updateGroupName(from flyer: Athlete?) {
        if let flyer = flyer {
            if let name = flyer.name?.trimmingCharacters(in: .whitespacesAndNewlines),
               !name.isEmpty {
                groupName = name
            } else {
                groupName = "Unknown Flyer"
            }
        } else {
            groupName = "Select a Flyer"
        }
    }
}

// MARK: - Unified Stunt Group Assignment

/// Represents a stunt group assignment with all position assignments
struct StuntGroupAssignment {
    let flyer: Athlete?
    let spotter: Athlete?
    let mainBase: Athlete?
    let sideBase: Athlete?
    let frontSpot: Athlete?
    let groupName: String?
    
    // MARK: - Computed Properties
    
    var hasAnyAssignments: Bool {
        flyer != nil || spotter != nil || mainBase != nil || sideBase != nil || frontSpot != nil
    }
    
    var allAthletes: [Athlete] {
        [flyer, spotter, mainBase, sideBase, frontSpot].compactMap { $0 }
    }
    
    // MARK: - Conversion Methods
    
    /// Convert to string-based assignment for validation purposes
    var stringIds: StuntGroupStringAssignment {
        StuntGroupStringAssignment(
            selectedFlyerId: flyer?.objectID.uriRepresentation().absoluteString,
            selectedSpotterId: spotter?.objectID.uriRepresentation().absoluteString,
            selectedMainBaseId: mainBase?.objectID.uriRepresentation().absoluteString,
            selectedSideBaseId: sideBase?.objectID.uriRepresentation().absoluteString,
            selectedFrontSpotId: frontSpot?.objectID.uriRepresentation().absoluteString
        )
    }
    
    // MARK: - Initialization
    
    init(
        flyer: Athlete? = nil,
        spotter: Athlete? = nil,
        mainBase: Athlete? = nil,
        sideBase: Athlete? = nil,
        frontSpot: Athlete? = nil,
        groupName: String? = nil
    ) {
        self.flyer = flyer
        self.spotter = spotter
        self.mainBase = mainBase
        self.sideBase = sideBase
        self.frontSpot = frontSpot
        self.groupName = groupName
    }
}

// MARK: - String-based Assignment for Validation

/// String-based stunt group assignment used for validation
struct StuntGroupStringAssignment {
    let selectedFlyerId: String?
    let selectedSpotterId: String?
    let selectedMainBaseId: String?
    let selectedSideBaseId: String?
    let selectedFrontSpotId: String?
    
    /// All assigned IDs as an array, excluding nil and empty values
    var assignedIDs: [String] {
        [selectedFlyerId, selectedSpotterId, selectedMainBaseId, selectedSideBaseId, selectedFrontSpotId]
            .compactMap { $0 }
    }
    
    var hasAnyAssignments: Bool {
        !assignedIDs.isEmpty
    }
}
