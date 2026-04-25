//
//  PracticeMistakeRow.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/9/26.
//

import CheerRulesKit
import CoreData
import SwiftUI

/// Individual row displaying a mistake with expandable detail editor
struct PracticeMistakeRow: View {
    let mistake: PartialMistakeReport
    let allSkills: [Skill]
    let allStuntGroups: [StuntGroup]
    let attendanceStatuses: [Athlete: AttendanceStatus]
    let onUpdate: (PartialMistakeReport) -> Void
    let onRemove: () -> Void

    @State private var isExpanded = false

    // Local State for CollapsibleDeductionCard
    @State private var localType: PerformanceStatus?
    @State private var localAthlete: Athlete?
    @State private var localGroup: StuntGroup?
    @State private var localSkill: Skill?
    @State private var localAmount: Double = 0.0
    @State private var localNotes: String = "" // Unused but required by binding

    // Internal flags
    @State private var hasInitialized = false

    private var isComplete: Bool {
        mistake.isComplete
    }

    // MARK: - Computed Properties for Available Options

    private var availableMistakeTypes: [PerformanceStatus] {
        DeductionLogic.availableMistakeTypes(
            from: PerformanceStatus.allCases,
            filterBy: localSkill,
            exclude: [.hit, .notAttempted]
        )
    }

    private var availableAthletes: [Athlete] {
        // Universe of athletes comes from attendanceStatuses keys
        let universe = Array(attendanceStatuses.keys)

        return DeductionLogic.availableAthletes(
            from: universe,
            filterBy: localSkill,
            filterBy: localGroup,
            attendanceFilter: { attendanceStatuses[$0] == .present }
        )
    }

    private var availableStuntGroups: [StuntGroup] {
        // Use provided allStuntGroups or fallback to deriving from skills
        let universe: [StuntGroup]
        if !allStuntGroups.isEmpty {
            universe = allStuntGroups
        } else if !allSkills.isEmpty {
            universe = Array(
                // ⚡ Bolt: Use .lazy.compactMap().joined() instead of .compactMap().flatMap() to avoid
                // intermediate array allocations when flattening StuntGroup sets
                Set(allSkills.lazy.compactMap { $0.stuntGroups as? Set<StuntGroup> }.joined()))
        } else {
            universe = []
        }

        return DeductionLogic.availableStuntGroups(
            from: universe,
            filterBy: localSkill,
            attendanceFilter: { attendanceStatuses[$0] == .present }
        )
    }

    private var availableSkills: [Skill] {
        return allSkills
    }

    var body: some View {
        CollapsibleDeductionCard(
            type: $localType,
            athlete: $localAthlete,
            group: $localGroup,
            skill: $localSkill,
            amount: $localAmount,
            notes: $localNotes,
            isExpanded: $isExpanded,
            title: localType?.rawValue ?? "Mistake",
            availableTypes: availableMistakeTypes,
            availableAthletes: availableAthletes,
            availableGroups: availableStuntGroups,
            availableSkills: availableSkills,
            inputStyle: .pickers,
            showAmount: false,
            showNotes: false,
            isComplete: isComplete,
            warningMessage: isComplete ? nil : "Add Details",
            canDelete: true,
            onDelete: onRemove
        )
        .onAppear {
            syncState()
        }
        .onChange(of: mistake.mistakeType) { _, _ in syncState() }
        .onChange(of: mistake.athlete) { _, _ in syncState() }
        .onChange(of: mistake.stuntGroup) { _, _ in syncState() }
        .onChange(of: mistake.skill) { _, _ in syncState() }

        // Push updates when local state changes
        .onChange(of: localType) { _, _ in save() }
        .onChange(of: localAthlete) { _, _ in save() }
        .onChange(of: localGroup) { _, _ in save() }
        .onChange(of: localSkill) { _, _ in save() }
    }

    private func syncState() {
        if !hasInitialized || localType != mistake.mistakeType {
            localType = mistake.mistakeType
        }
        if !hasInitialized || localAthlete?.objectID != mistake.athlete?.objectID {
            localAthlete = mistake.athlete
        }
        if !hasInitialized || localGroup?.objectID != mistake.stuntGroup?.objectID {
            localGroup = mistake.stuntGroup
        }
        if !hasInitialized || localSkill?.objectID != mistake.skill?.objectID {
            localSkill = mistake.skill
        }

        if let type = mistake.mistakeType {
            localAmount = type.recommendedDeduction
        }

        hasInitialized = true
    }

    private func save() {
        guard hasInitialized else { return }

        // Only update if something changed to avoid loops
        if localType != mistake.mistakeType ||
           localAthlete?.objectID != mistake.athlete?.objectID ||
           localGroup?.objectID != mistake.stuntGroup?.objectID ||
           localSkill?.objectID != mistake.skill?.objectID {

            var updated = mistake
            updated.mistakeType = localType
            updated.athlete = localAthlete
            updated.stuntGroup = localGroup
            updated.skill = localSkill
            onUpdate(updated)

            // Update amount display if type changes
            if let type = localType {
                localAmount = type.recommendedDeduction
            }
        }
    }
}
