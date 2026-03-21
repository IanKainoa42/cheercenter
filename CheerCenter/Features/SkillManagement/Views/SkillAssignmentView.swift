//
//  SkillAssignmentView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/20/24.
//

import CoreData
import SwiftUI

/// Main view for managing skill assignments (athletes or stunt groups)
/// Extracted components are in SkillAssignmentView/ directory
struct SkillAssignmentView: View {
    @ObservedObject var skill: Skill
    let forceStuntGroupAssignment: Bool
    @EnvironmentObject var skillViewModel: SkillViewModel
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext

    @State private var selectedAthletes: Set<Athlete> = []
    @State private var isAssigning = false
    @State private var showingStuntGroupAssignment = false
    @State private var showingAthleteSelection = false
    @State private var pendingStuntGroupAssignment: StuntGroupAssignment?
    @State private var editingStuntGroup: StuntGroup?
    @State private var showingExistingGroupSelection = false
    @State private var showingQuickGroupCountSheet = false
    @State private var hasChanges = false
    @State private var showingClearAllConfirmation = false
    @State private var athletePendingRemoval: Athlete?
    @State private var stuntGroupPendingRemoval: StuntGroup?

    @FetchRequest private var athletes: FetchedResults<Athlete>

    init(skill: Skill, forceStuntGroupAssignment: Bool = false) {
        self.skill = skill
        self.forceStuntGroupAssignment = forceStuntGroupAssignment

        // Get athletes from the same team as this skill's routine
        guard !TestConfig.isRunningTests else {
            self._athletes = FetchRequest(
                sortDescriptors: [],
                predicate: NSPredicate(value: false)
            )
            return
        }
        self._athletes = CoreDataRequestBuilder.createAthleteFetchRequest(from: skill)
    }

    private var isStuntSkill: Bool {
        forceStuntGroupAssignment || skillViewModel.isStuntOrTossSkill(skill)
    }

    private var isIndividualSkill: Bool {
        !isStuntSkill
    }

    private var hasAssignments: Bool {
        if isStuntSkill {
            return (skill.stuntGroups?.count ?? 0) > 0
        } else {
            return (skill.athletes?.count ?? 0) > 0
        }
    }

    private var assignmentCount: Int {
        if isStuntSkill {
            return skill.stuntGroups?.count ?? 0
        } else {
            return skill.athletes?.count ?? 0
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                // Skill Header
                SkillHeaderView(skill: skill)

                // Assignment Type Description
                AssignmentDescriptionView(isStuntSkill: isStuntSkill)

                // Current Assignments
                if hasAssignments {
                    CurrentAssignmentsView(assignmentCount: assignmentCount) {
                        if isStuntSkill {
                            StuntGroupAssignmentsView(
                                skill: skill,
                                onEdit: { assignment, group in
                                    openStuntGroupAssignment(with: assignment, editingGroup: group)
                                },
                                onRemove: { stuntGroup in
                                    stuntGroupPendingRemoval = stuntGroup
                                }
                            )
                        } else {
                            AthleteAssignmentsView(
                                skill: skill,
                                onRemove: { athlete in
                                    athletePendingRemoval = athlete
                                }
                            )
                        }
                    }
                }

                // Assignment Actions
                AssignmentActionsView(
                    isStuntSkill: isStuntSkill,
                    hasAssignments: hasAssignments,
                    hasIndividualAssignments: hasIndividualAssignments,
                    isAssigning: isAssigning,
                    canQuickAssignGroups: maxQuickAssignGroupCount > 0,
                    onQuickAssignGroups: {
                        showingQuickGroupCountSheet = true
                    },
                    onCreateStuntGroup: {
                        openStuntGroupAssignment()
                    },
                    onAssignExistingGroup: {
                        showingExistingGroupSelection = true
                    },
                    onConvertAthleteAssignment: {
                        if let suggestion = suggestionFromIndividualAssignments() {
                            openStuntGroupAssignment(with: suggestion)
                        } else {
                            openStuntGroupAssignment()
                        }
                    },
                    onModifyAthletes: {
                        showingAthleteSelection = true
                    },
                    onClearAll: { showingClearAllConfirmation = true }
                )

                Spacer()
            }
            .padding()
            .navigationTitle("Assign \(skill.name ?? "Skill")")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(hasChanges ? "Done" : "Cancel") {
                        dismiss()
                    }
                    .fontWeight(hasChanges ? .semibold : .regular)
                }
            }
        }
        .onAppear {
            loadExistingAssignments()
            if let team {
                stuntGroupViewModel.setTeam(team)
            }
        }
        .sheet(isPresented: $showingStuntGroupAssignment) {
            NavigationStack {
                UnifiedStuntPositionView(
                    skill: skill,
                    attemptNumber: nil as Int?,
                    athletes: sortedAthletes,
                    isUpdating: editingStuntGroup != nil,
                    initialAssignment: pendingStuntGroupAssignment ?? defaultStuntGroupAssignment(),
                    onSave: { assignment in
                        Task {
                            await saveStuntGroupAssignment(assignment)
                        }
                    },
                    onCancel: {
                        editingStuntGroup = nil
                        pendingStuntGroupAssignment = nil
                        showingStuntGroupAssignment = false
                    }
                )
            }
            .environmentObject(skillViewModel)
            .environmentObject(stuntGroupViewModel)
        }
        .sheet(isPresented: $showingAthleteSelection) {
            AthleteSelectionSheet(
                title: hasAssignments ? "Modify Athletes" : "Assign Athletes",
                isUpdating: hasAssignments,
                athletes: Array(athletes),
                selectedAthletes: selectedAthletes,
                footerText: "Selected athletes will be assigned to \(skill.name ?? "this skill").",
                onSelect: { newSelection in
                    selectedAthletes = Set(newSelection)
                    hasChanges = true

                    Task {
                        skillViewModel.syncSkillAthletes(
                            newSelection, for: skill, context: viewContext)
                    }
                    showingAthleteSelection = false
                },
                onCancel: {
                    showingAthleteSelection = false
                }
            )
        }
        .sheet(isPresented: $showingExistingGroupSelection) {
            if let stuntGroups = CoreDataSafetyUtils.safeGetObjects(
                skill.stuntGroups, as: StuntGroup.self) {
                StuntGroupSelectionSheet(
                    title: hasAssignments ? "Modify Groups" : "Assign Groups",
                    isUpdating: hasAssignments,
                    stuntGroups: stuntGroupViewModel.stuntGroups,
                    currentlyAssignedGroups: Set(stuntGroups),
                    targetName: skill.name ?? "this skill",
                    onSelect: { selectedGroups in
                        showingExistingGroupSelection = false

                        let currentSet = Set(stuntGroups)
                        let newSet = Set(selectedGroups)

                        let toRemove = currentSet.subtracting(newSet)
                        let toAdd = newSet.subtracting(currentSet)

                        for group in toRemove {
                            skillViewModel.unassignStuntGroup(
                                group, from: skill, context: viewContext)
                        }

                        for group in toAdd {
                            skillViewModel.assignStuntGroup(group, to: skill, context: viewContext)
                        }

                        hasChanges = true
                    },
                    onCancel: {
                        showingExistingGroupSelection = false
                    }
                )
            } else {
                StuntGroupSelectionSheet(
                    title: hasAssignments ? "Modify Groups" : "Assign Groups",
                    isUpdating: hasAssignments,
                    stuntGroups: stuntGroupViewModel.stuntGroups,
                    currentlyAssignedGroups: [],
                    targetName: skill.name ?? "this skill",
                    onSelect: { groups in
                        showingExistingGroupSelection = false
                        // Initial assignment - just add all
                        for group in groups {
                            skillViewModel.assignStuntGroup(group, to: skill, context: viewContext)
                        }
                        hasChanges = true
                    },
                    onCancel: {
                        showingExistingGroupSelection = false
                    }
                )
            }
        }
        .sheet(isPresented: $showingQuickGroupCountSheet) {
            QuickStuntGroupCountSheet(
                skillName: skill.name ?? "Skill",
                currentCount: assignmentCount,
                maximumCount: maxQuickAssignGroupCount,
                onApply: { newCount in
                    Task {
                        await applyQuickGroupCount(newCount)
                    }
                }
            )
        }
        .alert("Clear All Assignments", isPresented: $showingClearAllConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Clear All", role: .destructive) {
                clearAllAssignments()
            }
        } message: {
            Text(
                "Are you sure you want to remove all \(isStuntSkill ? "stunt group" : "athlete") assignments from '\(skill.name ?? "this skill")'? This cannot be undone."
            )
        }
        .alert("Remove Athlete", isPresented: .init(
            get: { athletePendingRemoval != nil },
            set: { if !$0 { athletePendingRemoval = nil } }
        )) {
            Button("Cancel", role: .cancel) {
                athletePendingRemoval = nil
            }
            Button("Remove", role: .destructive) {
                if let athlete = athletePendingRemoval {
                    removeAthlete(athlete)
                }
                athletePendingRemoval = nil
            }
        } message: {
            if let athlete = athletePendingRemoval {
                Text(
                    "Remove '\(athlete.name ?? "this athlete")' from '\(skill.name ?? "this skill")'?"
                )
            }
        }
        .alert("Remove Stunt Group", isPresented: .init(
            get: { stuntGroupPendingRemoval != nil },
            set: { if !$0 { stuntGroupPendingRemoval = nil } }
        )) {
            Button("Cancel", role: .cancel) {
                stuntGroupPendingRemoval = nil
            }
            Button("Remove", role: .destructive) {
                if let group = stuntGroupPendingRemoval {
                    removeStuntGroup(group)
                }
                stuntGroupPendingRemoval = nil
            }
        } message: {
            if let group = stuntGroupPendingRemoval {
                Text(
                    "Remove '\(group.name ?? "this group")' from '\(skill.name ?? "this skill")'?"
                )
            }
        }
    }

    // MARK: - Helper Methods

    private func loadExistingAssignments() {
        if isIndividualSkill {
            if let athletes = CoreDataSafetyUtils.safeGetObjects(skill.athletes, as: Athlete.self) {
                selectedAthletes = Set(athletes)
            }
        }
    }

    private func removeStuntGroup(_ stuntGroup: StuntGroup) {
        skillViewModel.unassignStuntGroup(stuntGroup, from: skill, context: viewContext)
        hasChanges = true
    }

    private func removeAthlete(_ athlete: Athlete) {
        skillViewModel.unassignAthlete(athlete, from: skill, context: viewContext)
        hasChanges = true
    }

    private func clearAllAssignments() {
        if isStuntSkill {
            if let stuntGroups = CoreDataSafetyUtils.safeGetObjects(
                skill.stuntGroups, as: StuntGroup.self) {
                for stuntGroup in stuntGroups {
                    skillViewModel.unassignStuntGroup(stuntGroup, from: skill, context: viewContext)
                }
            }
        } else {
            if let athletes = CoreDataSafetyUtils.safeGetObjects(skill.athletes, as: Athlete.self) {
                for athlete in athletes {
                    skillViewModel.unassignAthlete(athlete, from: skill, context: viewContext)
                }
            }
        }
        hasChanges = true
    }

    private var sortedAthletes: [Athlete] {
        Array(athletes)
    }

    private var individualAssignments: [Athlete] {
        guard let assigned = CoreDataSafetyUtils.safeGetObjects(skill.athletes, as: Athlete.self)
        else { return [] }
        return assigned.sorted { ($0.name ?? "") < ($1.name ?? "") }
    }

    private var hasIndividualAssignments: Bool {
        !individualAssignments.isEmpty
    }

    private var team: Team? {
        skill.routine?.team
    }

    private var maxQuickAssignGroupCount: Int {
        guard let team else { return 0 }
        return team.effectiveAthleteCount / 4
    }

    private func defaultStuntGroupAssignment() -> StuntGroupAssignment {
        StuntGroupAssignment(groupName: skill.name)
    }

    private func openStuntGroupAssignment(
        with assignment: StuntGroupAssignment? = nil, editingGroup: StuntGroup? = nil
    ) {
        pendingStuntGroupAssignment = assignment ?? defaultStuntGroupAssignment()
        editingStuntGroup = editingGroup
        showingStuntGroupAssignment = true
    }

    private func suggestionFromIndividualAssignments() -> StuntGroupAssignment? {
        guard let flyer = individualAssignments.first else { return nil }
        return StuntGroupAssignment(
            flyer: flyer,
            groupName: skill.name
        )
    }

    @MainActor
    private func saveStuntGroupAssignment(_ assignment: StuntGroupAssignment) async {
        guard let team else {
            AppLogger.error(
                "Cannot save stunt group assignment: team not found for skill \(skill.name ?? "Unknown")",
                category: .ui)
            return
        }

        isAssigning = true
        defer { isAssigning = false }

        if let group = editingStuntGroup {
            do {
                try await stuntGroupViewModel.updateStuntGroup(
                    group,
                    name: assignment.groupName ?? group.name ?? (skill.name ?? "Stunt Group"),
                    flyer: assignment.flyer,
                    spotter: assignment.spotter,
                    mainBase: assignment.mainBase,
                    sideBase: assignment.sideBase,
                    frontSpot: assignment.frontSpot
                )
            } catch {
                AppLogger.error(
                    "Failed to update stunt group: \(error.localizedDescription)", category: .ui)
            }
        } else {
            do {
                try await stuntGroupViewModel.createDynamicStuntGroup(
                    for: skill,
                    team: team,
                    flyer: assignment.flyer,
                    spotter: assignment.spotter,
                    mainBase: assignment.mainBase,
                    sideBase: assignment.sideBase,
                    frontSpot: assignment.frontSpot
                )
            } catch {
                AppLogger.error(
                    "Failed to create dynamic stunt group: \(error.localizedDescription)",
                    category: .ui)
            }
        }

        removeIndividualAssignmentsForStuntSkill()
        pendingStuntGroupAssignment = nil
        editingStuntGroup = nil
        showingStuntGroupAssignment = false
        loadExistingAssignments()
        hasChanges = true
    }

    private func removeIndividualAssignmentsForStuntSkill() {
        guard let athletes = CoreDataSafetyUtils.safeGetObjects(skill.athletes, as: Athlete.self)
        else { return }
        for athlete in athletes {
            skillViewModel.unassignAthlete(athlete, from: skill, context: viewContext)
        }
    }

    @MainActor
    private func applyQuickGroupCount(_ count: Int) async {
        guard let team else {
            AppLogger.error(
                "Cannot set stunt group count: team not found for skill \(skill.name ?? "Unknown")",
                category: .ui
            )
            return
        }

        isAssigning = true
        defer { isAssigning = false }

        do {
            try await stuntGroupViewModel.setAssignedGroupCount(
                for: skill,
                team: team,
                count: min(maxQuickAssignGroupCount, max(0, count))
            )
            removeIndividualAssignmentsForStuntSkill()
            skillViewModel.notifyAssignmentChange()
            loadExistingAssignments()
            hasChanges = true
            showingQuickGroupCountSheet = false
        } catch {
            AppLogger.error(
                "Failed to update stunt group count: \(error.localizedDescription)",
                category: .ui
            )
        }
    }
}
