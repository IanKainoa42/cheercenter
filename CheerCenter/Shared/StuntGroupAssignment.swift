//
//  StuntGroupAssignment.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation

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
