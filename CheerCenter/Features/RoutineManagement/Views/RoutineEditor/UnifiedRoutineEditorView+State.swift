//
//  UnifiedRoutineEditorView+State.swift
//  CheerCenter
//
//  Created by Ian Richardson on 12/20/24.
//

import Foundation
import SwiftUI

extension UnifiedRoutineEditorView {
    // MARK: - Supporting Types
    
    /// Lightweight snapshot of skill data for background processing
    /// Extracted from Core Data objects to minimize faulting and enable off-main-thread processing
    struct SkillSnapshot {
        let skill: Skill
        let sectionOrder: Int16
        let hasParentSequence: Bool
    }
    
    // MARK: - State Management
    
    /// Updates cached properties asynchronously to prevent blocking the main thread
    /// Heavy operations are performed off the main thread, with UI updates on MainActor
    @MainActor
    func updateCachedProperties() {
        // Extract value types from Core Data objects on main thread (required for Core Data access)
        // This creates a lightweight snapshot that can be processed off the main thread
        // IMPORTANT: Access properties in a way that minimizes Core Data faulting

        // Process skills in batches to avoid blocking the main thread with large datasets
        // Access only primitive properties to minimize Core Data faulting
        let skillsCount = skills.count
        let batchSize = 100  // Process 100 skills at a time

        // If there are many skills, process asynchronously in batches
        guard skillsCount > 0 else {
            groupedSkills = [:]
            sectionOrder = []
            return
        }

        // For small datasets, process immediately
        if skillsCount <= batchSize {
            let skillsSnapshot: [SkillSnapshot] = skills.map { skill in
                SkillSnapshot(
                    skill: skill,
                    sectionOrder: skill.sectionOrder,
                    hasParentSequence: skill.parentSequence != nil
                )
            }
            processSnapshot(skillsSnapshot, selectedSkills: selectedSkills)
        } else {
            // For large datasets, process in background batches
            Task.detached(priority: .userInitiated) {
                // Capture immutable values needed for batching on the main actor
                let snapshots: [SkillSnapshot] = await MainActor.run {
                    var collected: [SkillSnapshot] = []
                    for i in stride(from: 0, to: skillsCount, by: batchSize) {
                        let endIndex = min(i + batchSize, skillsCount)
                        let batch = Array(self.skills[i..<endIndex])
                        let batchSnapshots = batch.map { skill in
                            SkillSnapshot(
                                skill: skill,
                                sectionOrder: skill.sectionOrder,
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
                    self.processSnapshot(snapshots, selectedSkills: self.selectedSkills)
                }
            }
        }
    }

    /// Process skill snapshot and update cached properties
    @MainActor
    func processSnapshot(
        _ skillsSnapshot: [SkillSnapshot], selectedSkills: Set<Skill>
    ) {
        // Perform heavy computation off the main thread using value types, then update UI on main
        Task.detached(priority: .userInitiated) {
            // Filter out child skills (skills that belong to a sequence)
            let topLevelSkills = skillsSnapshot.filter { snapshot in
                !snapshot.hasParentSequence
            }

            // Group by section order using value types
            let groupedBySection = Dictionary(grouping: topLevelSkills) { snapshot in
                snapshot.sectionOrder
            }

            let sortedSectionOrder = groupedBySection.keys.sorted()

            // Hop back to main actor to map snapshots back to Core Data objects and update state
            await MainActor.run {
                // Map back to Core Data objects on main thread
                let newGroupedSkills: [Int16: [Skill]] = groupedBySection.reduce(into: [:]) {
                    result, pair in
                    let sectionOrder = pair.key
                    let skills = pair.value.map { $0.skill }
                    result[sectionOrder] = skills
                }

                if self.groupedSkills != newGroupedSkills {
                    self.groupedSkills = newGroupedSkills
                    self.sectionOrder = sortedSectionOrder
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

