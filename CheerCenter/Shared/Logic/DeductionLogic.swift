//
//  DeductionLogic.swift
//  CheerCenter
//
//  Created for architectural standardization.
//  Unified logic for determining available entities (Athletes, Groups, Skills, Types)
//  in deduction forms, ensuring consistent filtering across Practice and Competition modes.
//

import CheerRulesKit
import Foundation

struct DeductionLogic {

    // MARK: - Available Athletes Logic

    /// Returns a list of athletes filtered by the provided context (Skill, StuntGroup) and attendance.
    ///
    /// - Parameters:
    ///   - allAthletes: The complete list of athletes for the team (or context).
    ///   - skill: The currently selected skill (optional). If present, filters athletes to those in the skill.
    ///   - group: The currently selected stunt group (optional). If present, filters athletes to those in the group.
    ///   - attendanceFilter: An optional closure to filter by attendance (e.g., `isPresent`).
    /// - Returns: A sorted list of applicable athletes.
    static func availableAthletes(
        from allAthletes: [Athlete],
        filterBy skill: Skill?,
        filterBy group: StuntGroup?,
        attendanceFilter: ((Athlete) -> Bool)? = nil
    ) -> [Athlete] {
        var result = allAthletes

        // 1. Filter by Skill (if selected)
        if let skill = skill {
            // Gather all athletes associated with the skill (directly or via stunt groups)
            var associatedAthletes = Set<Athlete>()

            // Direct assignments
            if let directAthletes = skill.athletes as? Set<Athlete> {
                associatedAthletes.formUnion(directAthletes)
            }

            // Stunt group members
            if let stuntGroups = skill.stuntGroups as? Set<StuntGroup> {
                for group in stuntGroups {
                    associatedAthletes.formUnion(group.allAthletes)
                }
            }

            // Intersection: Only athletes that are associated with the skill AND in the current list
            result = result.filter { associatedAthletes.contains($0) }
        }

        // 2. Filter by Stunt Group (if selected)
        if let group = group {
            let groupAthleteSet = Set(group.allAthletes)
            result = result.filter { groupAthleteSet.contains($0) }
        }

        // 3. Filter by Attendance (if provided)
        if let attendanceFilter = attendanceFilter {
            result = result.filter(attendanceFilter)
        }

        // 4. Sort
        return result.sorted {
            AthleteNameFormatter.fullName(for: $0) < AthleteNameFormatter.fullName(for: $1)
        }
    }

    // MARK: - Available Stunt Groups Logic

    /// Returns a list of stunt groups filtered by the provided context (Skill) and attendance.
    ///
    /// - Parameters:
    ///   - allGroups: The complete list of stunt groups for the team.
    ///   - skill: The currently selected skill (optional).
    ///   - attendanceFilter: An optional closure to filter groups where ALL members are present.
    /// - Returns: A sorted list of applicable stunt groups.
    static func availableStuntGroups(
        from allGroups: [StuntGroup],
        filterBy skill: Skill?,
        attendanceFilter: ((Athlete) -> Bool)? = nil
    ) -> [StuntGroup] {
        var result = allGroups

        // 1. Filter by Skill (if selected)
        if let skill = skill, let skillGroups = skill.stuntGroups as? Set<StuntGroup> {
            let skillGroupSet = skillGroups
            result = result.filter { skillGroupSet.contains($0) }
        }

        // 2. Filter by Attendance (if provided)
        // A group is available only if ALL its members satisfy the filter (e.g. are present).
        if let attendanceFilter = attendanceFilter {
            result = result.filter { group in
                let members = group.allAthletes
                // If group has no members, it's technically "all present" (empty set logic),
                // but usually we want groups with members. Let's assume standard logic:
                return !members.isEmpty && members.allSatisfy(attendanceFilter)
            }
        }

        // 3. Sort
        return result.sorted { ($0.name ?? "") < ($1.name ?? "") }
    }

    // MARK: - Available Mistake Types Logic

    /// Returns a list of performance statuses filtered by the selected skill's type.
    ///
    /// - Parameters:
    ///   - allTypes: The universe of performance statuses (usually `PerformanceStatus.allCases`).
    ///   - skill: The currently selected skill (optional).
    ///   - excluded: A list of statuses to explicitly exclude (e.g., `.hit`, `.notAttempted`).
    /// - Returns: A filtered list of performance statuses.
    static func availableMistakeTypes(
        from allTypes: [PerformanceStatus],
        filterBy skill: Skill?,
        exclude excluded: [PerformanceStatus] = []
    ) -> [PerformanceStatus] {
        var result = allTypes

        // 1. Exclude specific types
        if !excluded.isEmpty {
            let excludedSet = Set(excluded)
            result = result.filter { !excludedSet.contains($0) }
        }

        // 2. Filter by Skill Type (if skill is selected)
        if let skill = skill {
            let skillType = SkillType.type(for: skill)
            result = result.filter { status in
                status.applicableSkillTypes.contains(skillType)
            }
        }

        return result
    }
}
