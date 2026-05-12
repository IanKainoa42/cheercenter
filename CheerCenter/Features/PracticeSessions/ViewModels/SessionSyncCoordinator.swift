//
//  SessionSyncCoordinator.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/9/26.
//

import CheerRulesKit
import Combine
import CoreData
import Foundation
import SwiftUI

/// Coordinates synchronization between attendance, skills, stunt groups, and run-thru types
@MainActor
final class SessionSyncCoordinator: ObservableObject {
    // MARK: - Dependencies

    private let formViewModel: SessionFormViewModel
    private weak var team: Team?
    private var cancellables = Set<AnyCancellable>()
    private var isSyncing = false

    // MARK: - Computed Properties

    private var allRoutineSkills: [Skill] {
        guard let routine = team?.routine else { return [] }
        return (routine.skills as? Set<Skill> ?? []).sorted {
            $0.name ?? "" < $1.name ?? ""
        }
    }

    // MARK: - Initialization

    init(formViewModel: SessionFormViewModel, team: Team? = nil) {
        self.formViewModel = formViewModel
        self.team = team
        setupSynchronization()
        setupAttendanceSync()
    }

    // MARK: - Public Methods

    func setTeam(_ team: Team) {
        self.team = team
    }

    // MARK: - Synchronization Setup

    private func setupSynchronization() {
        // Sync Type -> Skills
        formViewModel.$runThruType
            .dropFirst()
            .removeDuplicates()
            .sink { [weak self] type in
                self?.syncSkills(to: type)
            }
            .store(in: &cancellables)

        // Sync Skills -> Type
        formViewModel.$selectedSkills
            .dropFirst()
            .removeDuplicates()
            .sink { [weak self] skills in
                self?.syncType(to: skills)
            }
            .store(in: &cancellables)
    }

    private func setupAttendanceSync() {
        formViewModel.$attendanceStatuses
            .dropFirst() // Skip initial value
            .debounce(for: .milliseconds(100), scheduler: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.syncAttendanceChanges()
            }
            .store(in: &cancellables)
    }

    // MARK: - Skills Synchronization

    private func syncSkills(to type: RunThruType) {
        guard !isSyncing else { return }
        isSyncing = true
        defer { isSyncing = false }

        guard team?.routine != nil else { return }
        let allSkills = self.allRoutineSkills

        switch type {
        case .fullOut:
            if formViewModel.selectedSkills.count != allSkills.count {
                formViewModel.selectedSkills = Set(allSkills)
            }
        case .tumblingOnly:
            let tumblingSkills = allSkills.filter {
                SkillType.type(for: $0) == .tumbling
            }
            if formViewModel.selectedSkills != Set(tumblingSkills) {
                formViewModel.selectedSkills = Set(tumblingSkills)
            }
        case .stuntsOnly:
            // Refined filter based on definition in PerformanceBuilderService/SkillType
            let detailedStuntSkills = allSkills.filter {
                let type = SkillType.type(for: $0)
                return type == .stunting  // SkillType.type logic handles pyramids/stunts
            }
            if formViewModel.selectedSkills != Set(detailedStuntSkills) {
                formViewModel.selectedSkills = Set(detailedStuntSkills)
            }
        case .sectionsSelect:
            // Do not modify selected skills automatically
            break
        }
    }

    private func syncType(to skills: Set<Skill>) {
        guard !isSyncing else { return }
        isSyncing = true
        defer { isSyncing = false }

        let allSkills = Set(self.allRoutineSkills)

        if skills == allSkills {
            if formViewModel.runThruType != .fullOut {
                formViewModel.runThruType = .fullOut
            }
            return
        }

        let tumblingSkills = Set(allSkills.filter { SkillType.type(for: $0) == .tumbling })
        if skills == tumblingSkills {
            if formViewModel.runThruType != .tumblingOnly {
                formViewModel.runThruType = .tumblingOnly
            }
            return
        }

        let stuntSkills = Set(allSkills.filter { SkillType.type(for: $0) == .stunting })
        if skills == stuntSkills {
            if formViewModel.runThruType != .stuntsOnly {
                formViewModel.runThruType = .stuntsOnly
            }
            return
        }

        // If no preset matches, switch to sections/custom
        if formViewModel.runThruType != .sectionsSelect {
            formViewModel.runThruType = .sectionsSelect
        }
    }

    // MARK: - Attendance Synchronization

    /// Syncs stunt groups and skills based on current attendance statuses
    /// - Unchecks stunt groups where any member is absent/injured
    /// - Removes skills from attemptedSkills if the athlete is absent/injured
    func syncAttendanceChanges() {
        // Sync stunt groups: remove groups with absent/injured members
        var updatedAttemptedGroups = formViewModel.attemptedStuntGroups

        for (skill, groups) in formViewModel.attemptedStuntGroups {
            let unavailableGroups = groups.filter { group in
                let members = getStuntGroupMembers(group)
                return !members.allSatisfy { athlete in
                    formViewModel.attendanceStatuses[athlete] == .present
                }
            }

            if !unavailableGroups.isEmpty {
                var updatedGroups = groups
                unavailableGroups.forEach { updatedGroups.remove($0) }
                // Keep empty set to distinguish "user specified but all removed" from "never specified"
                updatedAttemptedGroups[skill] = updatedGroups
            }
        }

        formViewModel.attemptedStuntGroups = updatedAttemptedGroups

        // Sync skills: remove skills assigned to absent/injured athletes
         // ⚡ Bolt: Use .lazy.compactMap to avoid intermediate array allocations
        let unavailableAthletes = Set(
            formViewModel.attendanceStatuses.lazy.compactMap { $0.value != .present ? $0.key : nil }
        )

        if !unavailableAthletes.isEmpty {
            var updatedSelectedSkills = formViewModel.selectedSkills

            // Remove skills assigned to unavailable athletes
            for skill in formViewModel.selectedSkills {
                // Check if this is an individual athlete skill (tumbling/jumping)
                if let athletesSet = skill.athletes as? Set<Athlete> {
                    let assignedAthletes = Set(athletesSet)
                    let hasUnavailableAthlete = !assignedAthletes.isDisjoint(with: unavailableAthletes)

                    // If this skill is ONLY assigned to unavailable athletes, remove it
                    if hasUnavailableAthlete && assignedAthletes.isSubset(of: unavailableAthletes) {
                        updatedSelectedSkills.remove(skill)
                    }
                }
            }

            formViewModel.selectedSkills = updatedSelectedSkills
        }
    }

    // MARK: - Helper Methods

    /// Helper function to get all members of a stunt group
    private func getStuntGroupMembers(_ group: StuntGroup) -> [Athlete] {
        var members: [Athlete] = []
        if let flyer = group.flyer { members.append(flyer) }
        if let spotter = group.spotter { members.append(spotter) }
        if let mainBase = group.mainBase { members.append(mainBase) }
        if let sideBase = group.sideBase { members.append(sideBase) }
        if let frontSpot = group.frontSpot { members.append(frontSpot) }
        return members
    }
}
