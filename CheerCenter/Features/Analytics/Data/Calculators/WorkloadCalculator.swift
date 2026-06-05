//
//  WorkloadCalculator.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/5/25.
//

import CoreData
import Foundation

// Import required models and utilities
// Note: These imports will be resolved when the files are properly organized

/// Calculator for determining athlete workload across different skill categories
struct WorkloadCalculator {
    /// Calculate comprehensive workload analysis for an athlete
    /// - Parameter athlete: The athlete to analyze
    /// - Returns: Detailed workload breakdown including skill counts and assignments
    static func calculate(for athlete: Athlete) -> AthleteWorkload {
        guard let skills = athlete.skills as? Set<Skill> else {
            return AthleteWorkload(
                totalSkills: 0,
                stuntSkills: 0,
                tumblingPasses: 0,
                jumpSkills: 0,
                pyramidPositions: 0,
                tossSkills: 0,
                assignedStunts: [],
                assignedPasses: [],
                assignedJumps: [],
                assignedPositions: []
            )
        }

        var stuntCount = 0
        var tumblingCount = 0
        var jumpCount = 0
        var pyramidCount = 0
        var tossCount = 0

        var stunts: [StuntAssignment] = []
        var passes: [PassAssignment] = []
        var jumps: [JumpAssignment] = []
        var positions: [PositionAssignment] = []

        for skill in skills {
            guard CoreDataSafetyUtils.isValidObject(skill) else { continue }

            let skillName = skill.name ?? "Unknown"
            let difficulty = skill.difficulty ?? "Unknown"
            let sectionName = skill.sectionName ?? "Unknown"

            // Categorize by section name first (more reliable), then by skill name


            if sectionName.localizedCaseInsensitiveContains("stunt") || sectionName.localizedCaseInsensitiveContains("opening") {
                // Stunt skills
                if let stuntGroups = CoreDataSafetyUtils.safeGetObjects(skill.stuntGroups, as: StuntGroup.self),
                   !stuntGroups.isEmpty {
                    stuntCount += stuntGroups.count
                    for stuntGroup in stuntGroups {
                        let role = determineStuntRole(for: athlete, in: stuntGroup)
                        stunts.append(StuntAssignment(
                            stuntName: skillName,
                            role: role,
                            difficulty: difficulty,
                            section: sectionName
                        ))
                    }
                } else {
                    stuntCount += 1
                    stunts.append(StuntAssignment(
                        stuntName: skillName,
                        role: .spotter,
                        difficulty: difficulty,
                        section: sectionName
                    ))
                }
            } else if sectionName.localizedCaseInsensitiveContains("standing tumbling") {
                tumblingCount += 1
                passes.append(PassAssignment(
                    passName: skillName,
                    passType: .standingTumbling,
                    difficulty: difficulty,
                    section: sectionName
                ))
            } else if sectionName.localizedCaseInsensitiveContains("running tumbling") || sectionName.localizedCaseInsensitiveContains("tumbling") {
                tumblingCount += 1
                passes.append(PassAssignment(
                    passName: skillName,
                    passType: .runningTumbling,
                    difficulty: difficulty,
                    section: sectionName
                ))
            } else if sectionName.localizedCaseInsensitiveContains("jump") {
                jumpCount += 1
                jumps.append(JumpAssignment(
                    jumpName: skillName,
                    jumpType: JumpType.determineJumpType(from: skillName),
                    difficulty: difficulty,
                    section: sectionName
                ))
            } else if sectionName.localizedCaseInsensitiveContains("pyramid") {
                pyramidCount += 1
                positions.append(PositionAssignment(
                    positionName: skillName,
                    section: sectionName,
                    importance: PositionImportance.determineImportance(for: .spotter, in: sectionName)
                ))
            } else if sectionName.localizedCaseInsensitiveContains("toss") || sectionName.localizedCaseInsensitiveContains("basket") {
                if let stuntGroups = CoreDataSafetyUtils.safeGetObjects(skill.stuntGroups, as: StuntGroup.self),
                   !stuntGroups.isEmpty {
                    tossCount += stuntGroups.count
                } else {
                    tossCount += 1
                }
            } else {
                // Fallback: use skill name matching
                if OfficialSkillsData.shared.isStuntSkillName(skillName) {
                    stuntCount += 1
                } else if OfficialSkillsData.shared.isTumblingSkillName(skillName) {
                    tumblingCount += 1
                    let passType: PassType = OfficialSkillsData.shared.isRunningTumblingSkillName(skillName) ? .runningTumbling : .standingTumbling
                    passes.append(PassAssignment(
                        passName: skillName,
                        passType: passType,
                        difficulty: difficulty,
                        section: sectionName
                    ))
                } else if OfficialSkillsData.shared.isJumpSkillName(skillName) {
                    jumpCount += 1
                    jumps.append(JumpAssignment(
                        jumpName: skillName,
                        jumpType: JumpType.determineJumpType(from: skillName),
                        difficulty: difficulty,
                        section: sectionName
                    ))
                } else {
                    // Last resort: count as tumbling (most common uncategorized skill type)
                    tumblingCount += 1
                    passes.append(PassAssignment(
                        passName: skillName,
                        passType: .standingTumbling,
                        difficulty: difficulty,
                        section: sectionName
                    ))
                }
            }
        }

        if CoreDataSafetyUtils.isValidObject(athlete) {
            if let stuntGroups = CoreDataSafetyUtils.safeGetObjects(athlete.stuntGroupsAsFlyer, as: StuntGroup.self) {
                for group in stuntGroups {
                    positions.append(PositionAssignment(
                        positionName: "Flyer - \(group.name ?? "Unknown")",
                        section: "Stunts",
                        importance: PositionImportance.determineImportance(for: StuntRole.flyer, in: "Stunts")
                    ))
                }
            }
        }

        // Total = sum of all categories (so the numbers always add up)
        let total = stuntCount + tumblingCount + jumpCount + pyramidCount + tossCount

        return AthleteWorkload(
            totalSkills: total,
            stuntSkills: stuntCount,
            tumblingPasses: tumblingCount,
            jumpSkills: jumpCount,
            pyramidPositions: pyramidCount,
            tossSkills: tossCount,
            assignedStunts: stunts,
            assignedPasses: passes,
            assignedJumps: jumps,
            assignedPositions: positions
        )
    }

    /// Determine the athlete's role in a specific stunt group
    /// - Parameters:
    ///   - athlete: The athlete to check
    ///   - stuntGroup: The stunt group to analyze
    /// - Returns: The athlete's role in the stunt
    private static func determineStuntRole(for athlete: Athlete, in stuntGroup: StuntGroup) -> StuntRole {
        if CoreDataSafetyUtils.safeObjectComparison(stuntGroup.flyer, athlete) { return .flyer }
        if CoreDataSafetyUtils.safeObjectComparison(stuntGroup.mainBase, athlete) { return .mainBase }
        if CoreDataSafetyUtils.safeObjectComparison(stuntGroup.sideBase, athlete) { return .sideBase }
        if CoreDataSafetyUtils.safeObjectComparison(stuntGroup.frontSpot, athlete) { return .frontSpot }
        if CoreDataSafetyUtils.safeObjectComparison(stuntGroup.spotter, athlete) { return .spotter }
        return .spotter
    }
}
