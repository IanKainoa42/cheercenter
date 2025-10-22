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
        let allIDs = [
            selectedFlyerId,
            selectedSpotterId,
            selectedMainBaseId,
            selectedSideBaseId,
            selectedFrontSpotId
        ].compactMap { $0 }
        
        return Set(allIDs).count != allIDs.count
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
        
        switch role {
        case .flyer:
            return [selectedSpotterId, selectedMainBaseId, selectedSideBaseId, selectedFrontSpotId].contains { $0 == athleteId }
        case .spotter:
            return [selectedFlyerId, selectedMainBaseId, selectedSideBaseId, selectedFrontSpotId].contains { $0 == athleteId }
        case .mainBase:
            return [selectedFlyerId, selectedSpotterId, selectedSideBaseId, selectedFrontSpotId].contains { $0 == athleteId }
        case .sideBase:
            return [selectedFlyerId, selectedSpotterId, selectedMainBaseId, selectedFrontSpotId].contains { $0 == athleteId }
        case .frontSpot:
            return [selectedFlyerId, selectedSpotterId, selectedMainBaseId, selectedSideBaseId].contains { $0 == athleteId }
        }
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
