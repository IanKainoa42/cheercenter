//
//  UnifiedRoutineEditorView+State.swift
//  CheerCenter
//
//  Created by Ian Richardson on 12/20/24.
//

import CheerRulesKit
import CoreData
import Foundation
import SwiftUI

extension UnifiedRoutineEditorView {
    // MARK: - Supporting Types

    /// Lightweight snapshot of skill data for background processing
    /// Extracted from Core Data objects to minimize faulting and enable off-main-thread processing
    struct SkillSnapshot: Sendable {
        let objectIDURI: URL
        let sectionOrder: Int16
        let displayOrder: Int16
        let hasParentSequence: Bool
    }

    // MARK: - State Management

    // Accessors for Core Data on MainActor; adjust to match your environment
    private var managedObjectContext: NSManagedObjectContext {
        routine.managedObjectContext ?? PersistenceController.shared.container.viewContext
    }
    private var persistentStoreCoordinator: NSPersistentStoreCoordinator? { managedObjectContext.persistentStoreCoordinator }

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
                    objectIDURI: skill.objectID.uriRepresentation(),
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
                            objectIDURI: skill.objectID.uriRepresentation(),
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
        // Capture immutable inputs for concurrency
        let snapshotData = skillsSnapshot
        let currentSectionOrder = sectionOrder
        let useSections = useSectionEntities

        Task(priority: .userInitiated) {
            // Perform pure calculation off the main actor
            let (groupedBySection, finalSectionOrder) = await Self.calculateSkillGroups(
                snapshots: snapshotData,
                useSectionEntities: useSections,
                sectionOrder: currentSectionOrder
            )

            // Hop back to MainActor to resolve objectIDs and update UI state
            await MainActor.run {
                // Resolve object IDs back to Skill instances using the current context
                var newGroupedSkills: [Int16: [Skill]] = [:]

                for (section, idURIs) in groupedBySection {
                    var skillsForSection: [Skill] = []
                    skillsForSection.reserveCapacity(idURIs.count)
                    for uri in idURIs {
                        if let objectID = persistentStoreCoordinator?.managedObjectID(forURIRepresentation: uri),
                           let skill = try? managedObjectContext.existingObject(with: objectID) as? Skill {
                            skillsForSection.append(skill)
                        }
                    }
                    newGroupedSkills[section] = skillsForSection
                }

                if self.groupedSkills != newGroupedSkills {
                    self.groupedSkills = newGroupedSkills
                    self.sectionOrder = finalSectionOrder
                }

                // Update selected skills array (already Skill objects, no need to map)
                let selArray = Array(selectedSkills)
                if self.selectedSkillsArray != selArray {
                    self.selectedSkillsArray = selArray
                }

                // Update setup status
                self.updateSetupStatus()
            }
        }
    }

    nonisolated private static func calculateSkillGroups(
        snapshots: [SkillSnapshot],
        useSectionEntities: Bool,
        sectionOrder: [Int16]
    ) async -> ([Int16: [URL]], [Int16]) {
        // Filter out child skills
        let topLevel = snapshots.filter { !$0.hasParentSequence }

        // Group by section order
        let groupedBySection = Dictionary(grouping: topLevel) { $0.sectionOrder }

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

        // Sort within sections and return URIs only
        var result: [Int16: [URL]] = [:]
        for (section, snaps) in groupedBySection {
            let sorted = snaps.sorted { $0.displayOrder < $1.displayOrder }
            result[section] = sorted.map { $0.objectIDURI }
        }

        // Ensure all sections exist
        for sectionNum in finalOrder where result[sectionNum] == nil {
            result[sectionNum] = []
        }

        return (result, finalOrder)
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
