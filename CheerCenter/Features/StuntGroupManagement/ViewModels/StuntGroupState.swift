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

    /// ID of the stunt group being edited (if any), to exclude it from "other assignments" checks.
    var editingStuntGroupID: UUID?

    /// Map of Athlete ObjectID -> Group Name for athletes assigned to other stunt groups.
    /// This helps identify if an athlete is already busy in another group.
    // swiftlint:disable:next nsmanagedobjectid
    @Published var otherAssignments: [NSManagedObjectID: String] = [:]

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
            return "Each athlete can only be assigned to one position."
        } else if !isFormValid {
            return "A stunt group requires at least a flyer, a spotter, and a main base."
        }
        return "An unknown validation error occurred."
    }

    /// Provides a critical error message that should block the UI or be displayed prominently.
    /// Returns nil if the form is just incomplete (e.g. missing required fields) but otherwise valid.
    var criticalValidationMessage: String? {
        if hasDuplicateAssignments {
            return "Each athlete can only be assigned to one position."
        }
        return nil
    }

    // MARK: - Methods

    /// Updates the `otherAssignments` map by checking all stunt groups in the team.
    /// Excludes the current group being edited.
    func updateOtherAssignments() {
        guard let team = team, let groups = team.stuntGroups as? Set<StuntGroup> else {
            otherAssignments = [:]
            return
        }

        // swiftlint:disable:next nsmanagedobjectid
        var map: [NSManagedObjectID: String] = [:]
        for group in groups {
            // Skip the group we are currently editing
            if let editingID = editingStuntGroupID, group.id == editingID {
                continue
            }

            let members = [
                group.flyer, group.spotter, group.mainBase, group.sideBase, group.frontSpot,
            ].compactMap { $0 }

            for member in members {
                // If an athlete is in multiple groups, the last one visited wins.
                // Ideally we'd show all, but one is sufficient for a "busy" warning.
                map[member.objectID] = group.name ?? "Unnamed Group"
            }
        }
        otherAssignments = map
    }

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
        self.editingStuntGroupID = stuntGroup.id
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
