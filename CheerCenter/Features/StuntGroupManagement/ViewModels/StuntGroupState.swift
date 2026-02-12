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
    static let defaultGroupName = NSLocalizedString(
        "Select a Flyer", comment: "Default group name when no flyer selected")
    static let unknownFlyerName = NSLocalizedString(
        "Unknown Flyer", comment: "Default group name when flyer is unknown")

    @Published var selectedFlyer: Athlete? {
        didSet {
            updateGroupName(from: selectedFlyer)
        }
    }
    @Published var selectedSpotter: Athlete?
    @Published var selectedMainBase: Athlete?
    @Published var selectedSideBase: Athlete?
    @Published var selectedFrontSpot: Athlete?
    @Published var groupName: String = StuntGroupState.defaultGroupName

    /// Whether the group name should automatically update when the flyer changes.
    /// Defaults to true for new groups, but should be set to false when editing existing groups.
    var shouldAutoUpdateName: Bool = true

    /// Context for uniqueness checks
    weak var team: Team?
    var context: NSManagedObjectContext?

    // MARK: - Computed Properties

    var hasAnyAssignments: Bool {
        selectedFlyer != nil || selectedSpotter != nil || selectedMainBase != nil
            || selectedSideBase != nil || selectedFrontSpot != nil
    }

    var allSelectedAthletes: Set<Athlete> {
        Set(
            [
                selectedFlyer,
                selectedSpotter,
                selectedMainBase,
                selectedSideBase,
                selectedFrontSpot,
            ].compactMap { $0 })
    }

    /// Checks if the form has the minimum required positions filled.
    var isFormValid: Bool {
        let hasFlyer = selectedFlyer != nil
        let hasSpotter = selectedSpotter != nil
        let hasMainBase = selectedMainBase != nil
        let hasValidName = !groupName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        return hasFlyer && hasSpotter && hasMainBase && !hasDuplicateAssignments && hasValidName
    }

    /// Returns a list of required positions that are currently empty.
    var missingRequiredPositions: [String] {
        var missing: [String] = []
        if selectedFlyer == nil { missing.append(NSLocalizedString("Flyer", comment: "Stunt role")) }
        if selectedSpotter == nil { missing.append(NSLocalizedString("Spotter", comment: "Stunt role")) }
        if selectedMainBase == nil { missing.append(NSLocalizedString("Main Base", comment: "Stunt role")) }
        return missing
    }

    /// Checks if any athlete is assigned to more than one position.
    var hasDuplicateAssignments: Bool {
        // If the count of unique athletes is less than the total number of non-nil assignments, there are duplicates.
        let allAssignments = [
            selectedFlyer, selectedSpotter, selectedMainBase, selectedSideBase, selectedFrontSpot,
        ].compactMap { $0 }
        return allSelectedAthletes.count < allAssignments.count
    }

    /// Returns a map of currently assigned athlete IDs to their roles.
    /// Optimized for O(1) lookup in UI loops to prevent redundant dictionary construction.
    // swiftlint:disable:next nsmanagedobjectid
    var currentAssignments: [NSManagedObjectID: StuntRole] {
        // swiftlint:disable:next nsmanagedobjectid
        var map = [NSManagedObjectID: StuntRole]()
        if let flyer = selectedFlyer { map[flyer.objectID] = .flyer }
        if let spotter = selectedSpotter { map[spotter.objectID] = .spotter }
        if let mainBase = selectedMainBase { map[mainBase.objectID] = .mainBase }
        if let sideBase = selectedSideBase { map[sideBase.objectID] = .sideBase }
        if let frontSpot = selectedFrontSpot { map[frontSpot.objectID] = .frontSpot }
        return map
    }

    /// Provides a user-facing error message for the current validation state.
    var validationErrorMessage: String {
        if hasDuplicateAssignments {
            return NSLocalizedString("Each athlete can only be assigned to one position.", comment: "Validation error")
        } else if !missingRequiredPositions.isEmpty {
            let missingList = missingRequiredPositions.joined(separator: ", ")
            return String(format: NSLocalizedString("Missing required positions: %@", comment: "Validation error"), missingList)
        } else if !isFormValid {
            return NSLocalizedString("A valid group name is required.", comment: "Validation error")
        }
        return NSLocalizedString("An unknown validation error occurred.", comment: "Validation error")
    }

    // MARK: - Methods

    func clearAllSelections() {
        selectedFlyer = nil
        selectedSpotter = nil
        selectedMainBase = nil
        selectedSideBase = nil
        selectedFrontSpot = nil
        groupName = StuntGroupState.defaultGroupName
    }

    func clearOtherAssignments(for athlete: Athlete, excluding role: StuntRole) {
        if role != .flyer && selectedFlyer?.objectID == athlete.objectID { selectedFlyer = nil }
        if role != .spotter && selectedSpotter?.objectID == athlete.objectID { selectedSpotter = nil }
        if role != .mainBase && selectedMainBase?.objectID == athlete.objectID { selectedMainBase = nil }
        if role != .sideBase && selectedSideBase?.objectID == athlete.objectID { selectedSideBase = nil }
        if role != .frontSpot && selectedFrontSpot?.objectID == athlete.objectID { selectedFrontSpot = nil }
    }

    func isAthleteSelectedInOtherPosition(_ athlete: Athlete?, excluding role: StuntRole) -> Bool {
        guard let athlete = athlete else { return false }

        var positions: [StuntRole: Athlete?] = [
            .flyer: selectedFlyer,
            .spotter: selectedSpotter,
            .mainBase: selectedMainBase,
            .sideBase: selectedSideBase,
            .frontSpot: selectedFrontSpot,
        ]

        // Remove the role we are currently assigning to, so we only check *other* positions.
        positions.removeValue(forKey: role)

        // Check if the athlete exists in any of the other positions by objectID.
        return positions.values.contains { $0?.objectID == athlete.objectID }
    }

    func getAssignedRole(for athlete: Athlete) -> String? {
        let positions: [StuntRole: Athlete?] = [
            .flyer: selectedFlyer,
            .spotter: selectedSpotter,
            .mainBase: selectedMainBase,
            .sideBase: selectedSideBase,
            .frontSpot: selectedFrontSpot,
        ]

        for (role, assignedAthlete) in positions {
            if let assigned = assignedAthlete, assigned.objectID == athlete.objectID {
                return role.rawValue
            }
        }
        return nil
    }

    func resetAutoNaming() {
        shouldAutoUpdateName = true
        updateGroupName(from: selectedFlyer)
    }

    func updateGroupName(from flyer: Athlete?) {
        guard shouldAutoUpdateName else { return }

        // Use centralized naming logic with uniqueness check if context is available
        groupName = StuntGroupNamingUtils.generateNameFromFlyer(
            flyer,
            team: team,
            context: context
        )
    }

    // MARK: - Initialization

    init() {}

    init(from stuntGroup: StuntGroup) {
        self.selectedFlyer = stuntGroup.flyer
        self.selectedSpotter = stuntGroup.spotter
        self.selectedMainBase = stuntGroup.mainBase
        self.selectedSideBase = stuntGroup.sideBase
        self.selectedFrontSpot = stuntGroup.frontSpot
        if let name = stuntGroup.name?.trimmingCharacters(in: .whitespacesAndNewlines),
            !name.isEmpty {
            self.groupName = name
            // If a custom name is loaded, prevent auto-updating
            self.shouldAutoUpdateName = false
        } else {
            self.groupName = StuntGroupState.defaultGroupName
        }
        self.shouldAutoUpdateName = false
    }

    /// Configures the state from a StuntGroupAssignment struct
    func configure(with assignment: StuntGroupAssignment) {
        self.selectedFlyer = assignment.flyer
        self.selectedSpotter = assignment.spotter
        self.selectedMainBase = assignment.mainBase
        self.selectedSideBase = assignment.sideBase
        self.selectedFrontSpot = assignment.frontSpot
        if let name = assignment.groupName?.trimmingCharacters(in: .whitespacesAndNewlines),
            !name.isEmpty {
            self.groupName = name
        } else {
            self.groupName = StuntGroupState.defaultGroupName
        }
    }
}
