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
    @Published var selectedFlyerId: NSManagedObjectID?
    @Published var selectedSpotterId: NSManagedObjectID?
    @Published var selectedMainBaseId: NSManagedObjectID?
    @Published var selectedSideBaseId: NSManagedObjectID?
    @Published var selectedFrontSpotId: NSManagedObjectID?
    @Published var groupName: String = ""
    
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
            selectedFrontSpotId
        ].compactMap { $0 })
    }
    
    // MARK: - Methods
    
    func clearAllSelections() {
        selectedFlyerId = nil
        selectedSpotterId = nil
        selectedMainBaseId = nil
        selectedSideBaseId = nil
        selectedFrontSpotId = nil
    }
    
    func isAthleteSelectedInOtherPosition(_ athleteId: NSManagedObjectID?, excluding role: StuntRole) -> Bool {
        guard let athleteId = athleteId else { return false }
        
        let excludingIndex = StuntRole.allCases.firstIndex(of: role) ?? 0
        
        switch excludingIndex {
        case 0: // flyer
            return selectedSpotterId == athleteId || selectedMainBaseId == athleteId || selectedSideBaseId == athleteId || selectedFrontSpotId == athleteId
        case 1: // spotter
            return selectedFlyerId == athleteId || selectedMainBaseId == athleteId || selectedSideBaseId == athleteId || selectedFrontSpotId == athleteId
        case 2: // mainBase
            return selectedFlyerId == athleteId || selectedSpotterId == athleteId || selectedSideBaseId == athleteId || selectedFrontSpotId == athleteId
        case 3: // sideBase
            return selectedFlyerId == athleteId || selectedSpotterId == athleteId || selectedMainBaseId == athleteId || selectedFrontSpotId == athleteId
        case 4: // frontSpot
            return selectedFlyerId == athleteId || selectedSpotterId == athleteId || selectedMainBaseId == athleteId || selectedSideBaseId == athleteId
        default:
            return false
        }
    }
    
    func updateGroupName(from flyer: Athlete?) {
        if let flyer = flyer {
            groupName = flyer.name ?? NSLocalizedString("Unknown Flyer", comment: "Default group name when flyer is unknown")
        } else {
            groupName = NSLocalizedString("Select a Flyer", comment: "Default group name when no flyer selected")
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
        self.groupName = stuntGroup.name ?? ""
    }
}
