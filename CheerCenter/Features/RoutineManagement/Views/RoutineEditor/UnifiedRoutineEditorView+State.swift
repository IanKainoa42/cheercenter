//
//  UnifiedRoutineEditorView+State.swift
//  CheerCenter
//
//  Created by Ian Richardson on 12/20/24.
//

import CoreData
import Foundation
import SwiftUI

extension UnifiedRoutineEditorView {
    // MARK: - Supporting Types

    /// Lightweight snapshot of skill data for background processing
    /// Extracted from Core Data objects to minimize faulting and enable off-main-thread processing
    struct SkillSnapshot {
        let skill: Skill
        let sectionOrder: Int16
        let displayOrder: Int16
        let hasParentSequence: Bool
    }

    // MARK: - State Management

    /// Updates cached properties asynchronously to prevent blocking the main thread
    /// Heavy operations are performed off the main thread, with UI updates on MainActor
    @MainActor
    func updateCachedProperties() {
        // First, determine section order from Section entities (preferred) or fall back to skills
        let sections = routine.sections?.allObjects as? [Section] ?? []
        let sectionsSorted = sections.sorted { $0.order < $1.order }

        // Use Section entities if they exist, otherwise derive from skills
        var determinedSectionOrder: [Int16]
        if !sectionsSorted.isEmpty {
            // Use Section entities - always include Section 1 even if empty
            determinedSectionOrder = sectionsSorted.map { $0.order }
            // Ensure Section 1 is always present
            if !determinedSectionOrder.contains(1) {
                determinedSectionOrder = [1] + determinedSectionOrder
            }
        } else {
            // Fallback: derive from skills (for backwards compatibility)
            // If we have no sections, we will rely on processSnapshot to derive them via grouping
            determinedSectionOrder = []
        }

        let skillsCount = skills.count

        // Handle Empty State
        if skillsCount == 0 {
            if !sectionsSorted.isEmpty {
                // No skills but sections exist - show empty sections
                groupedSkills = Dictionary(
                    uniqueKeysWithValues: determinedSectionOrder.map { ($0, [Skill]()) })
                sectionOrder = determinedSectionOrder
            } else {
                // No skills and no sections - ensure Section 1 is shown
                groupedSkills = [:]
                sectionOrder = [1]
            }
            return
        }

        let batchSize = 100

        // Use Section entities if available (passed as argument)
        let useSectionEntities = !sectionsSorted.isEmpty

        // Efficient Snapshot Creation
        if skillsCount <= batchSize {
            // Small dataset: Process immediately
            let snapshots = skills.map { skill in
                SkillSnapshot(
                    skill: skill,
                    sectionOrder: skill.sectionOrder,
                    displayOrder: skill.displayOrder,
                    hasParentSequence: skill.parentSequence != nil
                )
            }
            processSnapshot(
                snapshots,
                selectedSkills: selectedSkills,
                useSectionEntities: useSectionEntities,
                sectionOrder: determinedSectionOrder
            )
        } else {
            // Large dataset: Yield to Main Loop during creation to prevent frame drops
            Task {
                var snapshots: [SkillSnapshot] = []
                snapshots.reserveCapacity(skillsCount)

                // Process in chunks to allow UI updates
                for i in stride(from: 0, to: skillsCount, by: batchSize) {
                    let endIndex = min(i + batchSize, skillsCount)
                    let batch = skills[i..<endIndex]

                    let batchSnapshots = batch.map { skill in
                        SkillSnapshot(
                            skill: skill,
                            sectionOrder: skill.sectionOrder,
                            displayOrder: skill.displayOrder,
                            hasParentSequence: skill.parentSequence != nil
                        )
                    }
                    snapshots.append(contentsOf: batchSnapshots)

                    // Yield to let the UI breathe
                    await Task.yield()
                }

                // Pass to processor (which handles background grouping)
                self.processSnapshot(
                    snapshots,
                    selectedSkills: selectedSkills,
                    useSectionEntities: useSectionEntities,
                    sectionOrder: determinedSectionOrder
                )
            }
        }
    }

    /// Process skill snapshot and update cached properties
    @MainActor
    func processSnapshot(
        _ skillsSnapshot: [SkillSnapshot],
        selectedSkills: Set<Skill>,
        useSectionEntities: Bool = false,
        sectionOrder: [Int16] = []
    ) {
        // Perform heavy computation off the main thread using value types
        // structured concurrency: Task inherits priority and context, inner detached task avoids MainActor for heavy work
        Task {
            // Capture pure value types for the background task
            let snapshotData = skillsSnapshot
            let currentSelectedSkills = selectedSkills
            let currentSectionOrder = sectionOrder

            // Run pure calculation in background
            let (newGroupedSkills, finalSectionOrder) = await Task.detached(
                priority: .userInitiated
            ) {
                return Self.calculateSkillGroups(
                    snapshots: snapshotData,
                    useSectionEntities: useSectionEntities,
                    sectionOrder: currentSectionOrder
                )
            }.value

            // Update UI state on MainActor
            if self.groupedSkills != newGroupedSkills {
                self.groupedSkills = newGroupedSkills
                self.sectionOrder = finalSectionOrder
            }

            // Update selected skills array (already Skill objects, no need to map)
            let selArray = Array(currentSelectedSkills)
            if self.selectedSkillsArray != selArray {
                self.selectedSkillsArray = selArray
            }

            // Update setup status
            self.updateSetupStatus()
        }
    }

    /// Pure function for heavy skill grouping logic - safe to run on any thread
    private static func calculateSkillGroups(
        snapshots: [SkillSnapshot],
        useSectionEntities: Bool,
        sectionOrder: [Int16]
    ) -> ([Int16: [Skill]], [Int16]) {
        // Filter out child skills
        let topLevelSkills = snapshots.filter { !$0.hasParentSequence }

        // Group by section order
        let groupedBySection = Dictionary(grouping: topLevelSkills) { $0.sectionOrder }

        // Determine final section order
        var finalOrder: [Int16]
        if useSectionEntities && !sectionOrder.isEmpty {
            finalOrder = sectionOrder
        } else {
            finalOrder = groupedBySection.keys.sorted()
            if !finalOrder.contains(1) {
                finalOrder = [1] + finalOrder
            }
        }

        // Map back to Core Data objects (Skill is a class, but we are passing the reference from the snapshot)
        // Note: Accessing properties of ManagedObjects across threads can be risky IF they are faults.
        // However, SkillSnapshot holds the `Skill` reference.
        // The safest way is to NOT access `Skill` properties here if possible, or ensure they are not faults.
        // But the previous code was doing essentially this.
        // Ideally we should pass IDs and re-fetch, but that's expensive.
        // Since we are just grouping and returning the SAME instances, it's generally okay IF we don't access properties.
        // We accessed properties (sectionOrder) from the SNAPSHOT, which is a struct.
        // So we are just moving the `Skill` pointer around. Safe.

        var newGroupedSkills: [Int16: [Skill]] = [:]

        for (section, snapshots) in groupedBySection {
            let sorted = snapshots.sorted { $0.displayOrder < $1.displayOrder }
            newGroupedSkills[section] = sorted.map { $0.skill }
        }

        // Ensure all sections exist
        for sectionNum in finalOrder {
            if newGroupedSkills[sectionNum] == nil {
                newGroupedSkills[sectionNum] = []
            }
        }

        return (newGroupedSkills, finalOrder)
    }

    @MainActor
    private func updateSetupStatus() {
        let allSkills = self.skills
        if allSkills.isEmpty {
            self.isRoutineFullySetup = false
        } else {
            let assignedCount = allSkills.filter { skill in
                let hasAthletes = (skill.athletes?.count ?? 0) > 0
                let hasStuntGroups = (skill.stuntGroups?.count ?? 0) > 0
                return hasAthletes || hasStuntGroups
            }.count
            self.isRoutineFullySetup = (assignedCount == allSkills.count)
        }
    }
}
