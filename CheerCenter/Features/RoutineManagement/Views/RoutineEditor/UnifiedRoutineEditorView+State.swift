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
            let skillsCount = skills.count
            if skillsCount == 0 {
                // No skills and no sections - ensure Section 1 is shown
                groupedSkills = [:]
                sectionOrder = [1]
                return
            }
            // Process skills to determine sections
            let batchSize = 100
            if skillsCount <= batchSize {
                let skillsSnapshot: [SkillSnapshot] = skills.map { skill in
                    SkillSnapshot(
                        skill: skill,
                        sectionOrder: skill.sectionOrder,
                        displayOrder: skill.displayOrder,
                        hasParentSequence: skill.parentSequence != nil
                    )
                }
                processSnapshot(
                    skillsSnapshot, selectedSkills: selectedSkills, useSectionEntities: false)
                return
            } else {
                // For large datasets, process in background batches
                Task.detached(priority: .userInitiated) { [selectedSkills] in
                    let snapshots: [SkillSnapshot] = await MainActor.run {
                        // Re-validate skills count at execution time to prevent index out of bounds
                        // Use current count directly to avoid stale captured value
                        let currentSkillsCount = self.skills.count
                        let batchSize = 100

                        var collected: [SkillSnapshot] = []
                        for i in stride(from: 0, to: currentSkillsCount, by: batchSize) {
                            let endIndex = min(i + batchSize, currentSkillsCount)
                            // Double-check bounds before accessing array
                            guard i < currentSkillsCount else { break }
                            let batch = Array(self.skills[i..<endIndex])
                            let batchSnapshots = batch.map { skill in
                                SkillSnapshot(
                                    skill: skill,
                                    sectionOrder: skill.sectionOrder,
                                    displayOrder: skill.displayOrder,
                                    hasParentSequence: skill.parentSequence != nil
                                )
                            }
                            collected.append(contentsOf: batchSnapshots)
                        }
                        return collected
                    }
                    await MainActor.run {
                        self.processSnapshot(
                            snapshots, selectedSkills: selectedSkills, useSectionEntities: false)
                    }
                }
                return
            }
        }

        // Group skills by section order
        let skillsCount = skills.count
        let batchSize = 100

        if skillsCount == 0 {
            // No skills but sections exist - show empty sections
            groupedSkills = Dictionary(
                uniqueKeysWithValues: determinedSectionOrder.map { ($0, [Skill]()) })
            sectionOrder = determinedSectionOrder
            return
        }

        // For small datasets, process immediately
        if skillsCount <= batchSize {
            let skillsSnapshot: [SkillSnapshot] = skills.map { skill in
                SkillSnapshot(
                    skill: skill,
                    sectionOrder: skill.sectionOrder,
                    displayOrder: skill.displayOrder,
                    hasParentSequence: skill.parentSequence != nil
                )
            }
            processSnapshot(
                skillsSnapshot, selectedSkills: selectedSkills, useSectionEntities: true,
                sectionOrder: determinedSectionOrder)
        } else {
            // For large datasets, process in background batches
            Task.detached(priority: .userInitiated) { [determinedSectionOrder, selectedSkills] in
                // Capture immutable values needed for batching on the main actor
                let snapshots: [SkillSnapshot] = await MainActor.run {
                    // Re-validate skills count at execution time to prevent index out of bounds
                    // Use current count directly to avoid stale captured value
                    let currentSkillsCount = self.skills.count
                    let batchSize = 100

                    var collected: [SkillSnapshot] = []
                    for i in stride(from: 0, to: currentSkillsCount, by: batchSize) {
                        let endIndex = min(i + batchSize, currentSkillsCount)
                        // Double-check bounds before accessing array
                        guard i < currentSkillsCount else { break }
                        let batch = Array(self.skills[i..<endIndex])
                        let batchSnapshots = batch.map { skill in
                            SkillSnapshot(
                                skill: skill,
                                sectionOrder: skill.sectionOrder,
                                displayOrder: skill.displayOrder,
                                hasParentSequence: skill.parentSequence != nil
                            )
                        }
                        collected.append(contentsOf: batchSnapshots)
                    }
                    return collected
                }

                // Process the complete snapshot off the main thread using value types
                // Then hop back to the main actor to update UI state
                await MainActor.run {
                    self.processSnapshot(
                        snapshots, selectedSkills: selectedSkills, useSectionEntities: true,
                        sectionOrder: determinedSectionOrder)
                }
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
        // Perform heavy computation off the main thread using value types, then update UI on main
        Task.detached(priority: .userInitiated) { [selectedSkills, sectionOrder] in
            // Filter out child skills (skills that belong to a sequence)
            let topLevelSkills = skillsSnapshot.filter { snapshot in
                !snapshot.hasParentSequence
            }

            // Group by section order using value types
            let groupedBySection = Dictionary(grouping: topLevelSkills) { snapshot in
                snapshot.sectionOrder
            }

            // Determine final section order
            var finalSectionOrder: [Int16]
            if useSectionEntities && !sectionOrder.isEmpty {
                // Use provided section order from Section entities
                finalSectionOrder = sectionOrder
            } else {
                // Derive from skills
                finalSectionOrder = groupedBySection.keys.sorted()
                // Ensure Section 1 is always present
                if !finalSectionOrder.contains(1) {
                    finalSectionOrder = [1] + finalSectionOrder
                }
            }

            let finalSectionOrderCopy = finalSectionOrder
            let groupedBySectionCopy = groupedBySection

            // Hop back to main actor to map snapshots back to Core Data objects and update state
            await MainActor.run { [finalSectionOrderCopy, groupedBySectionCopy] in
                // Map back to Core Data objects on main thread, sorted by displayOrder
                var newGroupedSkills: [Int16: [Skill]] = groupedBySectionCopy.reduce(into: [:]) {
                    result, pair in
                    let sectionOrder = pair.key
                    // Sort by displayOrder within each section
                    let sortedSnapshots = pair.value.sorted { $0.displayOrder < $1.displayOrder }
                    let skills = sortedSnapshots.map { $0.skill }
                    result[sectionOrder] = skills
                }

                // Ensure all sections in finalSectionOrder exist in groupedSkills (even if empty)
                for sectionNum in finalSectionOrderCopy {
                    if newGroupedSkills[sectionNum] == nil {
                        newGroupedSkills[sectionNum] = []
                    }
                }

                if self.groupedSkills != newGroupedSkills {
                    self.groupedSkills = newGroupedSkills
                    self.sectionOrder = finalSectionOrderCopy
                }

                // Update selected skills array (already Skill objects, no need to map)
                if self.selectedSkillsArray != Array(selectedSkills) {
                    self.selectedSkillsArray = Array(selectedSkills)
                }

                // Update setup status
                // Check if we have skills and if they all have athletes assigned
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
    }
}
